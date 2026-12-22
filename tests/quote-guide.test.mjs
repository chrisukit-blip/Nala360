import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const html=readFileSync(new URL('../pilot.html',import.meta.url),'utf8');
const script=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const start=script.indexOf('const tradeTemplates=');
const section=script.slice(start,script.indexOf('function settings()',start));
const {tradeTemplates,suggestedRows}=new Function(section+';return {tradeTemplates,suggestedRows}')();
test('browser script parses',()=>assert.doesNotThrow(()=>new Function(script)));
for(const [trade,rows] of Object.entries(tradeTemplates)){
 test(trade+' selected work is added',()=>assert.equal(suggestedRows(trade,rows.map((_,i)=>i),[]).length,rows.length));
 test(trade+' does not fabricate quantities or prices',()=>assert.ok(suggestedRows(trade,rows.map((_,i)=>i),[]).every(x=>x.quantity===''&&x.unit_price==='')));
 test(trade+' skips invalid and existing selections',()=>assert.deepEqual(suggestedRows(trade,[0,0,-1,999],[rows[0][0].toUpperCase()]),[]));
}
test('guide safely adds selected blank quantities and incomplete lines are marked',()=>{
 const selected=[{value:'0',checked:true},{value:'1',checked:true}];
 const mk=(name='',qty='1',price='',unit='m²')=>({querySelector(s){return {value:({'.lname':name,'.lqty':qty,'.lprice':price,'.lunit':unit})[s]||''}},remove(){lines.children.splice(lines.children.indexOf(this),1)}});
 const lines={children:[mk()],querySelectorAll(){return this.children.map(x=>x.querySelector('.lname'))}},guideMessage={textContent:''};
 let count=0;const el={lines,aiResult:{querySelectorAll:()=>selected},guideMessage};
 const h=new Function('$','val','line','calc','itemUnit',section+';return {applyGuide,incompleteQuoteLines}')(id=>el[id],()=> 'Imbiancatura',r=>lines.children.push(mk(r.name,r.quantity,r.unit_price,r.unit)),()=>count++,n=>n.querySelector('.lunit').value);
 h.applyGuide();
 assert.equal(lines.children.length,2);assert.equal(h.incompleteQuoteLines(),2);assert.equal(count,1);assert.ok(selected.every(x=>!x.checked));
 lines.children=[mk('A','2','0'),mk('B','3','12.50'),mk('C','',''),mk('D','0','12')];assert.equal(h.incompleteQuoteLines(),2);
});