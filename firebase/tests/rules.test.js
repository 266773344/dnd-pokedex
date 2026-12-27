// Security-rules tests. Run via the Firestore emulator:
//   cd firebase/tests && npm install
//   firebase emulators:exec --only firestore --project demo-pokedex "npm --prefix firebase/tests test"
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  collection,
  query,
  where,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const sha256 = (s) => createHash('sha256').update(s).digest('hex');
const CID = 'camp1';
const CODE = 'ABC234';
const SECRET = 'old-secret-0123456789';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-pokedex',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(() => env.cleanup());

const db = (uid) => env.authenticatedContext(uid).firestore();

/** Campaign `camp1` with DM `dm` and member `p1`. */
async function seed() {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const f = ctx.firestore();
    await setDoc(doc(f, 'campaigns', CID), {
      name: 'Kanto', dmUid: 'dm', joinCode: CODE, dmRecoveryHash: sha256(SECRET),
    });
    await setDoc(doc(f, 'joinCodes', CODE), { campaignId: CID });
    await setDoc(doc(f, `campaigns/${CID}/members/dm`), { displayName: 'DM' });
    await setDoc(doc(f, `campaigns/${CID}/members/p1`), { displayName: 'Ash' });
    await setDoc(doc(f, `campaigns/${CID}/dex/25`), { level: 1, fields: [], audience: ['all'] });
  });
}

beforeEach(async () => {
  await env.clearFirestore();
  await seed();
});

describe('creating a campaign', () => {
  test('a signed-in user can create a campaign as its DM in one batch', async () => {
    const f = db('newdm');
    const b = writeBatch(f);
    b.set(doc(f, 'campaigns', 'c2'), {
      name: 'Johto', dmUid: 'newdm', joinCode: 'XYZ789',
      dmRecoveryHash: sha256('s'), createdAt: serverTimestamp(),
    });
    b.set(doc(f, 'joinCodes', 'XYZ789'), { campaignId: 'c2' });
    b.set(doc(f, 'campaigns/c2/members/newdm'), {
      displayName: 'Brock', joinedAt: serverTimestamp(),
    });
    await assertSucceeds(b.commit());
  });

  test('cannot create a campaign for someone else', async () => {
    await assertFails(setDoc(doc(db('x'), 'campaigns', 'c3'), {
      name: 'X', dmUid: 'dm', joinCode: 'Q', dmRecoveryHash: 'h',
    }));
  });

  test('cannot claim a join code for a campaign you do not run', async () => {
    await assertFails(setDoc(doc(db('x'), 'joinCodes', 'HIJACK'), { campaignId: CID }));
  });

  test('unauthenticated users cannot do anything', async () => {
    const f = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(f, 'joinCodes', CODE)));
    await assertFails(getDoc(doc(f, 'campaigns', CID)));
  });
});

describe('joining', () => {
  test('join codes can be looked up but not listed', async () => {
    await assertSucceeds(getDoc(doc(db('p2'), 'joinCodes', CODE)));
    await assertFails(getDocs(collection(db('p2'), 'joinCodes')));
  });

  test('joining with the right code works', async () => {
    await assertSucceeds(setDoc(doc(db('p2'), `campaigns/${CID}/members/p2`), {
      displayName: 'Misty', joinCode: CODE,
    }));
    await assertSucceeds(getDoc(doc(db('p2'), 'campaigns', CID)));
  });

  test('joining with a wrong code fails', async () => {
    await assertFails(setDoc(doc(db('p2'), `campaigns/${CID}/members/p2`), {
      displayName: 'Misty', joinCode: 'WRONG1',
    }));
  });

  test('cannot add somebody else as a member', async () => {
    await assertFails(setDoc(doc(db('p2'), `campaigns/${CID}/members/p3`), {
      displayName: 'Gary', joinCode: CODE,
    }));
  });

  test('non-members cannot read the campaign or its dex', async () => {
    await assertFails(getDoc(doc(db('stranger'), 'campaigns', CID)));
    await assertFails(getDocs(collection(db('stranger'), `campaigns/${CID}/dex`)));
  });
});

describe('the dex', () => {
  const playerDex = (uid) => getDocs(query(
    collection(db(uid), `campaigns/${CID}/dex`),
    where('audience', 'array-contains-any', ['all', uid]),
  ));

  test('players read the dex with the audience query, the DM reads it all', async () => {
    await assertSucceeds(playerDex('p1'));
    await assertFails(getDocs(collection(db('p1'), `campaigns/${CID}/dex`)));
    await assertSucceeds(getDocs(collection(db('dm'), `campaigns/${CID}/dex`)));
    await assertFails(playerDex('stranger'));
  });

  test('split party: entries for a subset stay hidden from the others', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const f = ctx.firestore();
      await setDoc(doc(f, `campaigns/${CID}/members/p2`), { displayName: 'Misty' });
      await setDoc(doc(f, `campaigns/${CID}/dex/7`), { level: 1, fields: [], audience: ['p1'] });
    });
    const ids = async (uid) => (await playerDex(uid)).docs.map((d) => d.id).sort();
    assert.deepEqual(await ids('p1'), ['25', '7']);
    assert.deepEqual(await ids('p2'), ['25']);
    await assertSucceeds(getDoc(doc(db('p1'), `campaigns/${CID}/dex/7`)));
    await assertFails(getDoc(doc(db('p2'), `campaigns/${CID}/dex/7`)));
  });

  test('a dex entry needs an audience', async () => {
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/dex/1`), { level: 1, fields: [] }));
    await assertFails(
      setDoc(doc(db('dm'), `campaigns/${CID}/dex/1`), { level: 1, fields: [], audience: [] }),
    );
  });

  test('players cannot reveal, change or hide Pokémon', async () => {
    const f = db('p1');
    await assertFails(setDoc(doc(f, `campaigns/${CID}/dex/1`), { level: 2, fields: [], audience: ['all'] }));
    await assertFails(updateDoc(doc(f, `campaigns/${CID}/dex/25`), { level: 2 }));
    await assertFails(deleteDoc(doc(f, `campaigns/${CID}/dex/25`)));
  });

  test('the DM can reveal, upgrade and hide Pokémon', async () => {
    const f = db('dm');
    await assertSucceeds(setDoc(doc(f, `campaigns/${CID}/dex/1`), { level: 1, fields: ['flavor'], audience: ['all'] }));
    await assertSucceeds(updateDoc(doc(f, `campaigns/${CID}/dex/25`), { level: 2 }));
    await assertSucceeds(deleteDoc(doc(f, `campaigns/${CID}/dex/1`)));
  });

  test('invalid reveal levels are rejected', async () => {
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/dex/1`), { level: 7, fields: [], audience: ['all'] }));
  });
});

describe('cry broadcast', () => {
  const cry = { urls: ['https://x/25.ogg'], pitch: 1, speed: 1, nonce: '1', at: serverTimestamp(), audience: ['all'] };

  test('the DM can broadcast and members can listen', async () => {
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/live/cry`), cry));
    await assertSucceeds(getDoc(doc(db('p1'), `campaigns/${CID}/live/cry`)));
  });

  test('players cannot broadcast, strangers cannot listen', async () => {
    await assertFails(setDoc(doc(db('p1'), `campaigns/${CID}/live/cry`), cry));
    await assertFails(getDoc(doc(db('stranger'), `campaigns/${CID}/live/cry`)));
  });
});

describe('custom species', () => {
  const mon = { number: 1, names: { de: 'Flammkatz' }, types: ['fire'] };
  const path = `campaigns/${CID}/customSpecies/m1`;
  const list = (uid) => getDocs(collection(db(uid), `campaigns/${CID}/customSpecies`));

  test('only the DM can create and list custom species', async () => {
    await assertFails(setDoc(doc(db('p1'), path), mon));
    await assertFails(setDoc(doc(db('dm'), path), { ...mon, types: [] }));
    await assertSucceeds(setDoc(doc(db('dm'), path), mon));
    await assertSucceeds(list('dm'));
    await assertFails(list('p1'));
  });

  test('players can read one only after it was revealed', async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), path), mon));
    await assertFails(getDoc(doc(db('p1'), path)));
    await assertSucceeds(
      setDoc(doc(db('dm'), `campaigns/${CID}/dex/custom-m1`), { level: 1, fields: [], audience: ['all'] }),
    );
    await assertSucceeds(getDoc(doc(db('p1'), path)));
    await assertFails(getDoc(doc(db('stranger'), path)));
    await assertFails(updateDoc(doc(db('p1'), path), { number: 2 }));
  });
});

describe('custom species and split parties', () => {
  test('a custom species revealed to another player stays unreadable', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const f = ctx.firestore();
      await setDoc(doc(f, `campaigns/${CID}/members/p2`), { displayName: 'Misty' });
      await setDoc(doc(f, `campaigns/${CID}/customSpecies/m1`), { number: 1, types: ['fire'] });
      await setDoc(doc(f, `campaigns/${CID}/dex/custom-m1`), { level: 1, fields: [], audience: ['p2'] });
    });
    await assertFails(getDoc(doc(db('p1'), `campaigns/${CID}/customSpecies/m1`)));
    await assertSucceeds(getDoc(doc(db('p2'), `campaigns/${CID}/customSpecies/m1`)));
  });
});

describe('encounters', () => {
  const enc = { speciesKeys: ['25'], place: 'Route 1', audience: ['all'] };
  const playerLog = (uid) => getDocs(query(
    collection(db(uid), `campaigns/${CID}/encounters`),
    where('audience', 'array-contains-any', ['all', uid]),
  ));

  test('only the DM logs encounters; players read theirs', async () => {
    await assertFails(setDoc(doc(db('p1'), `campaigns/${CID}/encounters/e1`), enc));
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/encounters/e1`), { ...enc, audience: [] }));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/encounters/e1`), enc));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/encounters/e2`), { ...enc, audience: ['dm2'] }));
    assert.deepEqual((await playerLog('p1')).docs.map((d) => d.id), ['e1']);
    await assertFails(getDoc(doc(db('p1'), `campaigns/${CID}/encounters/e2`)));
    await assertFails(playerLog('stranger'));
  });
});

describe('trainer icon', () => {
  test('players set their own map symbol, not others\'', async () => {
    await assertSucceeds(updateDoc(doc(db('p1'), `campaigns/${CID}/members/p1`), { icon: 'fire' }));
    await assertFails(updateDoc(doc(db('p1'), `campaigns/${CID}/members/dm`), { icon: 'fire' }));
    await assertFails(updateDoc(doc(db('p1'), `campaigns/${CID}/members/p1`), { icon: 'x'.repeat(30) }));
  });
});

describe('region map', () => {
  const place = { name: 'Alabastia', x: 0.3, y: 0.4, description: '', audience: [] };
  const seen = (uid, col) => getDocs(query(
    collection(db(uid), `campaigns/${CID}/${col}`),
    where('audience', 'array-contains-any', ['all', uid]),
  ));

  beforeEach(() => env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), `campaigns/${CID}/members/p2`), { displayName: 'Misty' })));

  test('undiscovered places stay hidden until the DM reveals them', async () => {
    await assertFails(setDoc(doc(db('p1'), `campaigns/${CID}/places/a`), place));
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/places/a`), { ...place, x: 'left' }));
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/places/a`), { ...place, x: 3 }));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/places/a`), place));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/places/b`), { ...place, audience: ['p1'] }));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/places/c`), { ...place, x: 1, audience: ['all'] }));
    assert.deepEqual((await seen('p1', 'places')).docs.map((d) => d.id).sort(), ['b', 'c']);
    assert.deepEqual((await seen('p2', 'places')).docs.map((d) => d.id), ['c']);
    await assertFails(getDoc(doc(db('p1'), `campaigns/${CID}/places/a`)));
    await assertFails(getDocs(collection(db('p1'), `campaigns/${CID}/places`)));
  });

  test('party markers are only seen by their group', async () => {
    const marker = { x: 0.5, y: 0.25, audience: ['p1'] };
    await assertFails(setDoc(doc(db('p1'), `campaigns/${CID}/markers/m`), marker));
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/markers/m`), { ...marker, audience: [] }));
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/markers/m`), { audience: ['p1'] }));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/markers/m`), marker));
    assert.equal((await seen('p1', 'markers')).size, 1);
    assert.equal((await seen('p2', 'markers')).size, 0);
  });
});

describe('quests', () => {
  const quest = { title: 'Find the lost Evoli', kind: 'quest', status: 'open', description: '', place: '', audience: ['all'] };
  const seen = (uid) => getDocs(query(
    collection(db(uid), `campaigns/${CID}/quests`),
    where('audience', 'array-contains-any', ['all', uid]),
  ));

  beforeEach(() => env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), `campaigns/${CID}/members/p2`), { displayName: 'Misty' })));

  test('only the DM writes quests; players see what is shared with them', async () => {
    await assertFails(setDoc(doc(db('p1'), `campaigns/${CID}/quests/a`), quest));
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/quests/a`), { ...quest, kind: 'side' }));
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/quests/a`), { ...quest, title: '' }));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/quests/a`), quest));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/quests/b`), { ...quest, kind: 'rumor', audience: ['p2'] }));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/quests/draft`), { ...quest, audience: [] }));
    assert.deepEqual((await seen('p1')).docs.map((d) => d.id), ['a']);
    assert.deepEqual((await seen('p2')).docs.map((d) => d.id).sort(), ['a', 'b']);
    await assertFails(getDoc(doc(db('p1'), `campaigns/${CID}/quests/draft`)));
    await assertFails(deleteDoc(doc(db('p1'), `campaigns/${CID}/quests/a`)));
    await assertSucceeds(deleteDoc(doc(db('dm'), `campaigns/${CID}/quests/a`)));
  });
});

describe('team', () => {
  const mon = { ownerUid: 'p1', speciesKey: '25', nickname: 'Blitz', level: 5 };
  const path = `campaigns/${CID}/team/t1`;

  test('players manage their own team, everyone in the party sees it', async () => {
    await assertSucceeds(setDoc(doc(db('p1'), path), mon));
    await assertSucceeds(updateDoc(doc(db('p1'), path), { level: 6 }));
    await assertSucceeds(getDocs(collection(db('dm'), `campaigns/${CID}/team`)));
    await assertFails(getDocs(collection(db('stranger'), `campaigns/${CID}/team`)));
  });

  test("players can't touch others' Pokémon or create them for others", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), `campaigns/${CID}/members/p2`), { displayName: 'Misty' });
      await setDoc(doc(ctx.firestore(), path), mon);
    });
    await assertFails(updateDoc(doc(db('p2'), path), { level: 99 }));
    await assertFails(deleteDoc(doc(db('p2'), path)));
    await assertFails(setDoc(doc(db('p2'), `campaigns/${CID}/team/t2`), mon));
    await assertFails(updateDoc(doc(db('p1'), path), { ownerUid: 'p2' }));
  });

  test('the DM can give and adjust Pokémon', async () => {
    await assertSucceeds(setDoc(doc(db('dm'), path), mon));
    await assertSucceeds(updateDoc(doc(db('dm'), path), { hp: 3 }));
    await assertSucceeds(deleteDoc(doc(db('dm'), path)));
  });
});

describe('DM notes', () => {
  const path = `campaigns/${CID}/dmPrivate/25`;

  test('only the DM can read and write them', async () => {
    await assertSucceeds(setDoc(doc(db('dm'), path), { notes: 'Lair boss', hp: '22' }));
    await assertSucceeds(getDoc(doc(db('dm'), path)));
    await assertFails(getDoc(doc(db('p1'), path)));
    await assertFails(setDoc(doc(db('p1'), path), { notes: 'x' }));
  });
});

describe('regions', () => {
  test('only the DM manages regions, members can read them', async () => {
    const path = `campaigns/${CID}/regions/r1`;
    await assertSucceeds(setDoc(doc(db('dm'), path), { name: 'Finsterwald' }));
    await assertFails(setDoc(doc(db('dm'), path), { name: '' }));
    await assertFails(setDoc(doc(db('p1'), path), { name: 'Meins' }));
    await assertSucceeds(getDocs(collection(db('p1'), `campaigns/${CID}/regions`)));
    await assertFails(getDoc(doc(db('stranger'), path)));
    await assertFails(deleteDoc(doc(db('p1'), path)));
    await assertSucceeds(deleteDoc(doc(db('dm'), path)));
  });
});

describe('trainers', () => {
  const pokemon = (ownerUid, extra = {}) => ({
    ownerUid, speciesKey: '25', formId: null, nickname: '', level: 5,
    shiny: false, heldItem: null, moves: ['thunder-shock'], ...extra,
  });
  const path = `campaigns/${CID}/team/a`;

  test('players manage their own Pokémon only', async () => {
    await assertSucceeds(setDoc(doc(db('p1'), path), pokemon('p1')));
    await assertSucceeds(updateDoc(doc(db('p1'), path), { level: 6 }));
    await assertFails(updateDoc(doc(db('p1'), path), { ownerUid: 'dm' }));
    await assertFails(setDoc(doc(db('p1'), `campaigns/${CID}/team/b`), pokemon('p2')));
    await assertSucceeds(updateDoc(doc(db('dm'), path), { ownerUid: 'p2' }));
    await assertFails(updateDoc(doc(db('p1'), path), { level: 7 }));
    await assertFails(deleteDoc(doc(db('p1'), path)));
    await assertSucceeds(getDocs(collection(db('p1'), `campaigns/${CID}/team`)));
    await assertFails(getDoc(doc(db('stranger'), path)));
    await assertSucceeds(deleteDoc(doc(db('dm'), path)));
  });

  test('levels stay between 1 and 20', async () => {
    await assertFails(setDoc(doc(db('p1'), path), pokemon('p1', { level: 0 })));
    await assertFails(setDoc(doc(db('p1'), path), pokemon('p1', { level: 21 })));
  });

  test('entries from older app versions can still be changed', async () => {
    const old = { ownerUid: 'p1', speciesKey: '25', nickname: '', level: null,
      hp: 5, maxHp: 10, moves: 'Donnerschock', notes: '' };
    await assertSucceeds(setDoc(doc(db('p1'), path), old));
    await assertSucceeds(updateDoc(doc(db('p1'), path), { hp: 4 }));
    await assertSucceeds(updateDoc(doc(db('p1'), path), { level: 5, moves: ['thunder-shock'] }));
    await assertFails(updateDoc(doc(db('p1'), path), { hp: 'viel' }));
    await assertFails(updateDoc(doc(db('p1'), path), { moves: 7 }));
  });

  test('bags belong to one trainer; the DM can fill them', async () => {
    const bag = { items: { potion: 2 } };
    await assertSucceeds(setDoc(doc(db('p1'), `campaigns/${CID}/bags/p1`), bag));
    await assertFails(setDoc(doc(db('p1'), `campaigns/${CID}/bags/dm`), bag));
    await assertSucceeds(setDoc(doc(db('dm'), `campaigns/${CID}/bags/p1`), bag));
    await assertFails(setDoc(doc(db('stranger'), `campaigns/${CID}/bags/stranger`), bag));
  });
});

describe('admin privileges', () => {
  test('players cannot make themselves DM or rename the campaign', async () => {
    await assertFails(updateDoc(doc(db('p1'), 'campaigns', CID), { dmUid: 'p1' }));
    await assertFails(updateDoc(doc(db('p1'), 'campaigns', CID), { name: 'Mine' }));
  });

  test('the DM can rename the campaign but not give away the DM role by accident', async () => {
    await assertSucceeds(updateDoc(doc(db('dm'), 'campaigns', CID), { name: 'Kanto II' }));
    await assertFails(updateDoc(doc(db('dm'), 'campaigns', CID), { dmUid: 'p1' }));
  });

  test('the DM can kick a player; players can leave but not kick', async () => {
    await assertFails(deleteDoc(doc(db('p1'), `campaigns/${CID}/members/dm`)));
    await assertSucceeds(deleteDoc(doc(db('p1'), `campaigns/${CID}/members/p1`)));
    await seed();
    await assertSucceeds(deleteDoc(doc(db('dm'), `campaigns/${CID}/members/p1`)));
  });
});

describe('DM recovery', () => {
  test('the correct secret transfers the DM role and must rotate the hash', async () => {
    const f = db('dm-new-install');
    await assertFails(updateDoc(doc(f, 'campaigns', CID), {
      dmUid: 'dm-new-install', recoveryProof: SECRET, // hash not rotated
    }));
    await assertSucceeds(updateDoc(doc(f, 'campaigns', CID), {
      dmUid: 'dm-new-install', recoveryProof: SECRET, dmRecoveryHash: sha256('new-secret'),
    }));
    // The old secret is now useless, even though it's visible in the doc.
    await assertFails(updateDoc(doc(db('p1'), 'campaigns', CID), {
      dmUid: 'p1', recoveryProof: SECRET, dmRecoveryHash: sha256('evil'),
    }));
  });

  test('a wrong secret is rejected', async () => {
    await assertFails(updateDoc(doc(db('p1'), 'campaigns', CID), {
      dmUid: 'p1', recoveryProof: 'guess', dmRecoveryHash: sha256('evil'),
    }));
  });
});
