// Who may read and write what with firestore.rules, on the local emulator.
//   npm i @firebase/rules-unit-testing firebase   (in a scratch folder)
//   firebase emulators:exec --only firestore "node firestore_rules_test.mjs"
// with firestore.rules beside this file and the emulator on port 8085.
import {initializeTestEnvironment as init, assertFails as no, assertSucceeds as ok} from '@firebase/rules-unit-testing';
import {readFileSync} from 'fs';
import {doc,setDoc,getDoc,getDocs,updateDoc,deleteDoc,collection,query,where,Bytes,writeBatch,setLogLevel} from 'firebase/firestore';
setLogLevel('silent');
const env=await init({projectId:'demo-x',firestore:{rules:readFileSync('firestore.rules','utf8'),host:'127.0.0.1',port:8085}});
const U={min:['minister','p-min'],sec:['secretariat',''],sg:['secretaryGeneral','p-as'],dc:['cabinetDirector','p-dc'],wri:['adviser','p-be'],pro:['chargeDeMission','p-km'],dir:['director','p-sb'],adm:['superAdmin','']};
await env.withSecurityRulesDisabled(async c=>{const d=c.firestore();
 for(const[k,[role,personId]]of Object.entries(U))await setDoc(doc(d,'users',k),{role,personId});
 await setDoc(doc(d,'meta/bootstrap'),{});
 await setDoc(doc(d,'grants/p-be'),{items:['speeches:minister']});
 await setDoc(doc(d,'grants/p-km'),{items:['protocol:minister']});
 await setDoc(doc(d,'appointments/v'),{hostId:'minister',kind:'visit',createdBy:'sec'});
 await setDoc(doc(d,'appointments/e'),{hostId:'minister',kind:'mission',createdBy:'pro'});
 await setDoc(doc(d,'meetings/m'),{hostId:'minister',inviteeIds:['p-sb']});
 await setDoc(doc(d,'meetings/msg'),{hostId:'sg',inviteeIds:[]});
 await setDoc(doc(d,'speeches/s'),{hostId:'minister',uploadedBy:'wri',file:'files/f'});
 await setDoc(doc(d,'speeches/s2'),{hostId:'minister',uploadedBy:'sec',file:'files/f2'});
 await setDoc(doc(d,'speeches/ssg'),{hostId:'sg',uploadedBy:'sg',file:'files/f3'});
 for(const [f,by,h] of [['f','wri','minister'],['f2','sec','minister'],['f3','sg','sg']])await setDoc(doc(d,'files',f),{hostId:h,kind:'speech',by,data:Bytes.fromUint8Array(new Uint8Array(5))});
 await setDoc(doc(d,'files/voice'),{hostId:'minister',kind:'voice',by:'min',data:Bytes.fromUint8Array(new Uint8Array(5))});
});
const cc={};const db=u=>cc[u]??=env.authenticatedContext(u).firestore(); const anon=env.unauthenticatedContext().firestore();
let n=0,bad=0;const t=async(name,p)=>{n++;try{await p}catch(e){bad++;console.log('BAD',name,String(e).slice(0,200))}};
const ev=(by,x={})=>({hostId:'minister',kind:'mission',createdBy:by,visitorName:'x',...x});
const file=(by,x={})=>({hostId:'minister',kind:'speech',by,mime:'application/pdf',data:Bytes.fromUint8Array(new Uint8Array(9)),...x});
const sp=(u,h)=>getDocs(query(collection(db(u),'speeches'),where('hostId','==',h)));
const mt=(u,h)=>getDocs(query(collection(db(u),'meetings'),where('hostId','==',h)));
// events
await t('pro add',ok(setDoc(doc(db('pro'),'appointments/n1'),ev('pro'))));
await t('dc add',ok(setDoc(doc(db('dc'),'appointments/n2'),ev('dc'))));
await t('pro add visit',no(setDoc(doc(db('pro'),'appointments/n3'),ev('pro',{kind:'visit'}))));
await t('pro add sg',no(setDoc(doc(db('pro'),'appointments/n4'),ev('pro',{hostId:'sg'}))));
await t('pro as other',no(setDoc(doc(db('pro'),'appointments/n5'),ev('sec'))));
await t('wri add',no(setDoc(doc(db('wri'),'appointments/n6'),ev('wri'))));
await t('dir add',no(setDoc(doc(db('dir'),'appointments/n7'),ev('dir'))));
await t('pro edit own',ok(updateDoc(doc(db('pro'),'appointments/e'),{visitorName:'y'})));
await t('pro edit own to visit',no(updateDoc(doc(db('pro'),'appointments/e'),{kind:'visit'})));
await t('pro move office',no(updateDoc(doc(db('pro'),'appointments/e'),{hostId:'sg'})));
await t('pro edit visit',no(updateDoc(doc(db('pro'),'appointments/v'),{visitorName:'y'})));
await t('dc edit other',no(updateDoc(doc(db('dc'),'appointments/e'),{visitorName:'y'})));
await t('sec edit',ok(updateDoc(doc(db('sec'),'appointments/e'),{visitorName:'y'})));
// meetings
for(const u of ['pro','wri','dc'])await t(u+' meetings',ok(mt(u,'minister')));
await t('pro sg meetings',no(mt('pro','sg')));await t('dir meetings',no(mt('dir','minister')));
await t('dir own meeting',ok(getDocs(query(collection(db('dir'),'meetings'),where('inviteeIds','array-contains','p-sb')))));
// speeches
for(const u of ['min','sec','dc','wri'])await t(u+' reads sp',ok(sp(u,'minister')));
for(const u of ['pro','dir'])await t(u+' reads sp',no(sp(u,'minister')));
await t('wri reads sg',no(sp('wri','sg')));
await t('wri send',ok(setDoc(doc(db('wri'),'files/a1'),file('wri'))));
await t('wri send rec',ok(setDoc(doc(db('wri'),'speeches/a1'),{hostId:'minister',uploadedBy:'wri',file:'files/a1'})));
await t('wri send as other',no(setDoc(doc(db('wri'),'speeches/a2'),{hostId:'minister',uploadedBy:'sec'})));
await t('wri voice',no(setDoc(doc(db('wri'),'files/a3'),file('wri',{kind:'voice'}))));
await t('wri send sg',no(setDoc(doc(db('wri'),'files/a4'),file('wri',{hostId:'sg'}))));
await t('dc send',no(setDoc(doc(db('dc'),'speeches/a5'),{hostId:'minister',uploadedBy:'dc'})));
await t('dir send',no(setDoc(doc(db('dir'),'files/a6'),file('dir'))));
await t('min voice',ok(setDoc(doc(db('min'),'files/a7'),file('min',{kind:'voice'}))));
await t('text data',no(setDoc(doc(db('wri'),'files/a8'),file('wri',{data:'abc'}))));
await t('big',no(setDoc(doc(db('wri'),'files/a9'),file('wri',{data:Bytes.fromUint8Array(new Uint8Array(960000))}))));
await t('900k',ok(setDoc(doc(db('wri'),'files/a10'),file('wri',{data:Bytes.fromUint8Array(new Uint8Array(900*1024))}))));
await t('overwrite file',no(updateDoc(doc(db('wri'),'files/a1'),{mime:'x'})));
await t('wri get f',ok(getDoc(doc(db('wri'),'files/f'))));await t('dir get f',no(getDoc(doc(db('dir'),'files/f'))));
await t('wri get sg f',no(getDoc(doc(db('wri'),'files/f3'))));
await t('dir hears voice',ok(getDoc(doc(db('dir'),'files/voice'))));await t('anon voice',no(getDoc(doc(anon,'files/voice'))));
await t('list files',no(getDocs(collection(db('adm'),'files'))));
const rm=(u,s,f)=>{const b=writeBatch(db(u));b.delete(doc(db(u),'speeches',s));b.delete(doc(db(u),'files',f));return b.commit()};
await t('wri rm other',no(rm('wri','s2','f2')));await t('dir rm',no(rm('dir','s','f')));await t('wri rm own',ok(rm('wri','s','f')));await t('sec rm',ok(rm('sec','s2','f2')));
// grants, prefs
await t('own grant',ok(getDoc(doc(db('wri'),'grants/p-be'))));await t('missing own grant',ok(getDoc(doc(db('dir'),'grants/p-sb'))));
await t('other grant',no(getDoc(doc(db('dir'),'grants/p-be'))));await t('self grant',no(setDoc(doc(db('dir'),'grants/p-sb'),{items:['speeches:minister']})));
await t('sec grant',no(setDoc(doc(db('sec'),'grants/p-sb'),{items:[]})));await t('adm grant',ok(setDoc(doc(db('adm'),'grants/p-sb'),{items:['protocol:sg']})));await t('adm list',ok(getDocs(collection(db('adm'),'grants'))));
await t('dir now sg',ok(setDoc(doc(db('dir'),'appointments/z'),ev('dir',{hostId:'sg'}))));
await t('own pref',ok(setDoc(doc(db('dir'),'preferences/dir'),{sounds:{}})));await t('own pref read',ok(getDoc(doc(db('dir'),'preferences/dir'))));await t('other pref',no(getDoc(doc(db('sec'),'preferences/dir'))));
// bring in + voice instruction
await t('min desk',ok(setDoc(doc(db('min'),'summons/x'),{hostId:'minister',toPersonId:null,toDesk:true,status:'sent'})));
await t('dir desk',no(setDoc(doc(db('dir'),'summons/y'),{hostId:'minister',toDesk:true,status:'sent'})));
console.log(n+' checks, '+bad+' bad');await env.cleanup();process.exit(bad?1:0);
