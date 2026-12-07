const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, query, where, collection, serverTimestamp, Bytes, updateDoc, deleteDoc } = require('firebase/firestore');
const fs = require('fs');
(async () => {
 const env = await initializeTestEnvironment({projectId: 'demo-real-estate', firestore: {host:'127.0.0.1', port:8787, rules:fs.readFileSync(require('path').join(__dirname,'../../firestore.rules'),'utf8')}});
 const owner = env.authenticatedContext('owner').firestore();
 const other = env.authenticatedContext('other').firestore();
 const consumer = env.authenticatedContext('consumer').firestore();
 const untyped = env.authenticatedContext('untyped').firestore();
 const guest = env.unauthenticatedContext().firestore();
 const photo = n => Bytes.fromUint8Array(new Uint8Array(n));
 const listing = photos => ({title:'Test',type:'Apartment',governorate:'Luxor',location:'Luxor',mode:'rent',price:100,bedrooms:2,bathrooms:1,area:90,description:'',photoBytes:photos,ownerId:'owner',status:'available',createdAt:serverTimestamp(),lastConfirmedAt:serverTimestamp()});
 try {
  const profile = role => ({name:'Test', phone:'01012345678', role, createdAt:serverTimestamp()});
  await assertSucceeds(setDoc(doc(owner,'users/owner'),profile('owner')));
  await assertSucceeds(setDoc(doc(other,'users/other'),profile('owner')));
  await assertSucceeds(setDoc(doc(consumer,'users/consumer'),profile('consumer')));
  await assertFails(setDoc(doc(untyped,'users/untyped'),profile('admin')));
  await assertFails(setDoc(doc(untyped,'users/untyped'),{...profile('owner'),phone:'123'}));
  await assertFails(setDoc(doc(untyped,'users/someone-else'),profile('owner')));
  await assertFails(updateDoc(doc(consumer,'users/consumer'),{role:'owner'}));
  await assertFails(getDoc(doc(other,'users/owner')));
  await assertSucceeds(getDoc(doc(owner,'users/owner')));
  await assertFails(setDoc(doc(consumer,'properties/consumer'),{...listing([photo(1)]),ownerId:'consumer'}));
  await assertFails(setDoc(doc(untyped,'properties/untyped'),{...listing([photo(1)]),ownerId:'untyped'}));
  await assertSucceeds(setDoc(doc(owner,'properties/valid'),listing([photo(122880),photo(122880),photo(122880),photo(122880)])));
  await assertFails(setDoc(doc(owner,'properties/too-big'),listing([photo(122881)])));
  await assertFails(setDoc(doc(owner,'properties/too-many'),listing(Array(5).fill(photo(1)))));
  await assertFails(setDoc(doc(owner,'properties/empty'),listing([])));
  await assertFails(setDoc(doc(owner,'properties/empty-photo'),listing([photo(0)])));
  await assertFails(setDoc(doc(owner,'properties/string'),listing(['not bytes'])));
  await assertFails(setDoc(doc(other,'properties/wrong-owner'),listing([photo(1)])));
  await assertFails(setDoc(doc(guest,'properties/guest'),listing([photo(1)])));
  await assertFails(getDoc(doc(guest,'properties/valid')));
  await assertSucceeds(getDoc(doc(consumer,'properties/valid')));
  await assertSucceeds(updateDoc(doc(owner,'properties/valid'),{lastConfirmedAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(other,'properties/valid'),{lastConfirmedAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(owner,'properties/valid'),{photoBytes:[photo(2)]}));
  const viewing = (userId) => ({customerName:'Test',customerPhone:'01012345678',propertyId:'valid',propertyTitle:'Test',location:'Luxor',governorate:'Luxor',requestedDate: new Date(Date.now()+86400000),requestedTime:'12:00',status:'pending',userId,ownerId:'owner',createdAt:serverTimestamp()});
  await assertSucceeds(setDoc(doc(consumer,'viewing_requests/valid'),viewing('consumer')));
  const sample = userId => ({...viewing(userId),propertyId:'sample_rent',ownerId:null,isSample:true});
  await assertSucceeds(setDoc(doc(consumer,'viewing_requests/sample-ok'),sample('consumer')));
  await assertFails(setDoc(doc(owner,'viewing_requests/sample-owner'),sample('owner')));
  await assertFails(setDoc(doc(guest,'viewing_requests/sample-guest'),sample('consumer')));
  await assertFails(setDoc(doc(consumer,'viewing_requests/sample-other-uid'),sample('someone')));
  await assertFails(setDoc(doc(consumer,'viewing_requests/sample-no-marker'),(({isSample,...rest})=>rest)(sample('consumer'))));
  await assertFails(setDoc(doc(consumer,'viewing_requests/sample-owner-id'),{...sample('consumer'),ownerId:'owner'}));
  await assertFails(setDoc(doc(consumer,'viewing_requests/sample-bad-id'),{...sample('consumer'),propertyId:'valid'}));
  await assertFails(setDoc(doc(consumer,'viewing_requests/real-marked'),{...viewing('consumer'),isSample:true}));
  await assertFails(getDoc(doc(consumer,'viewing_requests/sample-ok')));
  await assertFails(getDoc(doc(other,'viewing_requests/sample-ok')));
  // Owner sees the requests on their own listings; nobody else does.
  const ownerRequests = () => getDocs(query(collection(owner,'viewing_requests'), where('ownerId','==','owner')));
  const ownRequests = () => getDocs(query(collection(consumer,'viewing_requests'), where('userId','==','consumer')));
  const otherRequests = () => getDocs(query(collection(other,'viewing_requests'), where('ownerId','==','owner')));
  const allRequests = () => getDocs(collection(consumer,'viewing_requests'));
  await assertSucceeds(ownerRequests());
  // The tenant who sent a request cannot read it back: it holds the owner's
  // own contact details once the owner's app stamps them.
  await assertFails(ownRequests());
  await assertFails(getDoc(doc(consumer,'viewing_requests/valid')));
  await assertFails(otherRequests());
  await assertFails(allRequests());
  await assertFails(getDocs(query(collection(guest,'viewing_requests'), where('ownerId','==','owner'))));
  // Only the owner can mark a request as seen, and only that field.
  await assertSucceeds(updateDoc(doc(owner,'viewing_requests/valid'),{seenAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(owner,'viewing_requests/valid'),{status:'accepted'}));
  await assertFails(updateDoc(doc(owner,'viewing_requests/valid'),{seenAt:serverTimestamp(),status:'accepted'}));
  await assertFails(updateDoc(doc(consumer,'viewing_requests/valid'),{seenAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(other,'viewing_requests/valid'),{seenAt:serverTimestamp()}));
  await assertFails(deleteDoc(doc(owner,'viewing_requests/valid')));
  // Owner contact lives on the request, written by the owner's own app.
  const ownerContact = {ownerName:'Owner Name', ownerPhone:'01012345678'};
  await assertSucceeds(updateDoc(doc(owner,'viewing_requests/valid'),ownerContact));
  await assertFails(updateDoc(doc(owner,'viewing_requests/valid'),{ownerName:'X',ownerPhone:'123'}));
  await assertFails(updateDoc(doc(owner,'viewing_requests/valid'),{...ownerContact,ownerPhone:'0101234567'}));
  await assertFails(updateDoc(doc(owner,'viewing_requests/valid'),{...ownerContact,status:'accepted'}));
  await assertFails(updateDoc(doc(consumer,'viewing_requests/valid'),ownerContact));
  await assertFails(updateDoc(doc(other,'viewing_requests/valid'),ownerContact));
  // A tenant cannot put an owner contact on the request it creates.
  await assertFails(setDoc(doc(consumer,'viewing_requests/with-contact'),{...viewing('consumer'),...ownerContact}));
  // No owner contact is readable by a consumer anywhere.
  await assertFails(getDoc(doc(consumer,'owner_contacts/owner')));
  await assertFails(getDoc(doc(consumer,'users/owner')));
  await assertFails(getDocs(collection(consumer,'owner_contacts')));
  await assertFails(setDoc(doc(owner,'viewing_requests/owner'),viewing('owner')));
  await assertFails(setDoc(doc(untyped,'viewing_requests/untyped'),viewing('untyped')));
  await assertFails(updateDoc(doc(consumer,'properties/valid'),{lastConfirmedAt:serverTimestamp()}));
  await assertSucceeds(setDoc(doc(owner,'properties/demo'),{...listing([photo(1)]),isDemo:true}));
  await assertFails(deleteDoc(doc(other,'properties/demo')));
  await assertFails(deleteDoc(doc(consumer,'properties/demo')));
  await assertFails(deleteDoc(doc(owner,'properties/valid')));
  await assertFails(updateDoc(doc(owner,'properties/valid'),{isDemo:true}));
  await assertSucceeds(deleteDoc(doc(owner,'properties/demo')));
  console.log('64 Firestore rules assertions passed');
 } finally { await env.cleanup(); }
})().catch(e => {console.error(e);process.exit(1)});
