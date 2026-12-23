import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const html=readFileSync(new URL('../pilot.html',import.meta.url),'utf8');
const script=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const profileSource=script.slice(script.indexOf('const professionalProfiles='),script.indexOf('function startDemo('));
const templateSource=script.slice(script.indexOf('const guidedQuestions='),script.indexOf('function suggestedRows('));
const p=new Function(profileSource+templateSource+';return {professionalProfiles,profileFor,profileId,profileRows,profileQuestion,professionSelectedRows,profileJobName,clientActivityHistory}')();
test('20 distinct profiles with supported default types and meaningful guidance',()=>{
 assert.equal(Object.keys(p.professionalProfiles).length,20);
 for(const [id,profile] of Object.entries(p.professionalProfiles)){
  assert.equal(p.profileId(id),id);assert.ok(['sopralluogo','appuntamento'].includes(profile.kind));assert.ok(p.profileRows(profile.trade,profile).length>0);assert.ok(p.profileQuestion(profile.trade,profile).length>12);
 }
});
test('unknown/prototype profile values fall back safely or reject on save',()=>{for(const x of ['toString','__proto__','***',null]){assert.equal(p.profileFor(x),p.professionalProfiles.edilizia);assert.throws(()=>p.profileId(x))}});
test('electricians and plumbers see distinct working templates',()=>{const a=p.profileFor('elettricista'),b=p.profileFor('idraulico');assert.equal(a.kind,'appuntamento');assert.ok(p.profileRows(a.trade,a).some(([x])=>x==='Punti luce'));assert.ok(p.profileRows(b.trade,b).some(([x])=>x==='Installazione sanitari'));});
test('beauty uses services and a scheduled appointment, not construction options',()=>{const h=p.profileFor('parrucchiere');assert.equal(h.kind,'appuntamento');assert.equal(p.profileJobName('appuntamento',h),'Appuntamento');assert.ok(p.profileRows('Altro',h).some(([x])=>x==='Colorazione'));assert.ok(p.profileRows('Altro',h).every(([x])=>!x.includes('Demolizion')));});
test('service proposals are explicit and leave quantity and price blank',()=>{const rows=p.profileRows('Altro',p.profileFor('parrucchiere'));assert.deepEqual(p.professionSelectedRows(rows,[1,1,2,99,-1],['taglio']),[{name:'Piega',unit:'pz',quantity:'',unit_price:''}]);});
test('history only contains selected customer and separates completed vs pending',()=>{const rows=[{id:'a',client_id:'x',due_at:'2026-12-01',completed:true},{id:'b',client_id:'x',due_at:'2026-12-02',completed:false},{id:'c',client_id:'y',due_at:'2026-12-03',completed:true},{id:'d',client_id:'x',due_at:'invalid',completed:true}];const h=p.clientActivityHistory('x',rows);assert.deepEqual(h.done.map(x=>x.id),['a']);assert.deepEqual(h.open.map(x=>x.id),['b'])});
test('profile saves preserve existing fields and role guard',()=>{assert.match(script,/details:\{\.\.\.company.details,profession:profileId/);assert.match(script,/case "settingsForm":\{if\(!canFinance\(\)\)/);assert.match(script,/details:\{profession:profileId\(val\("newProfession"\)\)\}/)});

test('agenda and daily dashboard share profession-specific labels',()=>{assert.equal(p.profileJobName('appuntamento',p.profileFor('idraulico')),'Intervento');assert.equal(p.profileJobName('appuntamento',p.profileFor('elettricista')),'Intervento');assert.match(script,/esc\(profileJobName\(j.kind,activeProfile\(\)\)\)/);assert.match(script,/j.completed\?"Completata":profileJobName\(j.kind,p\)/)});
