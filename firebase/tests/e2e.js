// Helper for manual end-to-end checks against the running emulators
// (firebase emulators:start --only auth,firestore --project dnd-pokedex).
// Acts with rules disabled, e.g. to play "the other phone".
//
//   node e2e.js seed                  campaign "e2e" with join code TEST23
//   node e2e.js reveal <key> <1|2>    reveal a species in campaign e2e
//   node e2e.js dump [campaignId]     print campaigns / members / dex
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { collection, doc, getDocs, setDoc, serverTimestamp } from 'firebase/firestore';

const env = await initializeTestEnvironment({
  projectId: 'dnd-pokedex',
  firestore: { host: '127.0.0.1', port: 8080 },
});
const [cmd, ...args] = process.argv.slice(2);

await env.withSecurityRulesDisabled(async (ctx) => {
  const db = ctx.firestore();
  if (cmd === 'seed') {
    await setDoc(doc(db, 'campaigns', 'e2e'), {
      name: 'E2E-Kampagne', dmUid: 'script-dm', joinCode: 'TEST23',
      dmRecoveryHash: 'x', createdAt: serverTimestamp(),
    });
    await setDoc(doc(db, 'joinCodes', 'TEST23'), { campaignId: 'e2e' });
    await setDoc(doc(db, 'campaigns/e2e/members/script-dm'), {
      displayName: 'Skript-DM', joinedAt: serverTimestamp(),
    });
  } else if (cmd === 'reveal') {
    const [key, level] = args;
    await setDoc(doc(db, `campaigns/e2e/dex/${key}`), {
      level: Number(level), fields: [], updatedAt: serverTimestamp(),
      firstSeenAt: serverTimestamp(),
    });
  } else if (cmd === 'dump') {
    const camps = await getDocs(collection(db, 'campaigns'));
    for (const c of camps.docs) {
      if (args[0] && c.id !== args[0]) continue;
      const { dmRecoveryHash, ...rest } = c.data();
      console.log('campaign', c.id, JSON.stringify(rest));
      for (const sub of ['members', 'dex']) {
        for (const d of (await getDocs(collection(db, `campaigns/${c.id}/${sub}`))).docs) {
          console.log(`  ${sub}/${d.id}`, JSON.stringify(d.data()));
        }
      }
    }
  }
});
await env.cleanup();
