// Security-rules tests. Run via the Firestore emulator:
//   cd firebase/tests && npm install
//   firebase emulators:exec --only firestore --project demo-pokedex "npm --prefix firebase/tests test"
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
    await setDoc(doc(f, `campaigns/${CID}/dex/25`), { level: 1, fields: [] });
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
  test('members can read the dex', async () => {
    await assertSucceeds(getDocs(collection(db('p1'), `campaigns/${CID}/dex`)));
  });

  test('players cannot reveal, change or hide Pokémon', async () => {
    const f = db('p1');
    await assertFails(setDoc(doc(f, `campaigns/${CID}/dex/1`), { level: 2, fields: [] }));
    await assertFails(updateDoc(doc(f, `campaigns/${CID}/dex/25`), { level: 2 }));
    await assertFails(deleteDoc(doc(f, `campaigns/${CID}/dex/25`)));
  });

  test('the DM can reveal, upgrade and hide Pokémon', async () => {
    const f = db('dm');
    await assertSucceeds(setDoc(doc(f, `campaigns/${CID}/dex/1`), { level: 1, fields: ['flavor'] }));
    await assertSucceeds(updateDoc(doc(f, `campaigns/${CID}/dex/25`), { level: 2 }));
    await assertSucceeds(deleteDoc(doc(f, `campaigns/${CID}/dex/1`)));
  });

  test('invalid reveal levels are rejected', async () => {
    await assertFails(setDoc(doc(db('dm'), `campaigns/${CID}/dex/1`), { level: 7, fields: [] }));
  });
});

describe('cry broadcast', () => {
  const cry = { urls: ['https://x/25.ogg'], pitch: 1, speed: 1, nonce: '1', at: serverTimestamp() };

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
      setDoc(doc(db('dm'), `campaigns/${CID}/dex/custom-m1`), { level: 1, fields: [] }),
    );
    await assertSucceeds(getDoc(doc(db('p1'), path)));
    await assertFails(getDoc(doc(db('stranger'), path)));
    await assertFails(updateDoc(doc(db('p1'), path), { number: 2 }));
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
  const path = `campaigns/${CID}/pokemon/a`;

  test('players manage their own Pokémon only', async () => {
    await assertSucceeds(setDoc(doc(db('p1'), path), pokemon('p1')));
    await assertSucceeds(updateDoc(doc(db('p1'), path), { level: 6 }));
    await assertFails(updateDoc(doc(db('p1'), path), { ownerUid: 'dm' }));
    await assertFails(setDoc(doc(db('p1'), `campaigns/${CID}/pokemon/b`), pokemon('p2')));
    await assertSucceeds(updateDoc(doc(db('dm'), path), { ownerUid: 'p2' }));
    await assertFails(updateDoc(doc(db('p1'), path), { level: 7 }));
    await assertFails(deleteDoc(doc(db('p1'), path)));
    await assertSucceeds(getDocs(collection(db('p1'), `campaigns/${CID}/pokemon`)));
    await assertFails(getDoc(doc(db('stranger'), path)));
    await assertSucceeds(deleteDoc(doc(db('dm'), path)));
  });

  test('levels stay between 1 and 20', async () => {
    await assertFails(setDoc(doc(db('p1'), path), pokemon('p1', { level: 0 })));
    await assertFails(setDoc(doc(db('p1'), path), pokemon('p1', { level: 21 })));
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
