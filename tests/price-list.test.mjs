import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const html=readFileSync(new URL('../pilot.html',import.meta.url),'utf8');
const script=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const section=script.slice(script.indexOf('function normalizedPriceText'),script.indexOf('function settings()'));
const api=new Function('trades',section+';return {priceCents,priceRecord,exactPriceMatch,catalogResults,catalogLine}')(['Imbiancatura','Piastrelle']);
const rows=[{id:'p1',name:'Tinteggiatura pareti',trade:'Imbiancatura',unit:'m²',unit_price_cents:1250,is_active:true},{id:'p2',name:'Tinteggiatura soffitti',trade:'Imbiancatura',unit:'m²',unit_price_cents:1500,is_active:false},{id:'p3',name:'Posa piastrelle',trade:'Piastrelle',unit:'m²',unit_price_cents:4200,is_active:true}];
test('browser script parses',()=>assert.doesNotThrow(()=>new Function(script)));
test('cent amounts, decimal comma and explicit zero',()=>{
 assert.equal(api.priceCents('12,50'),1250);assert.equal(api.priceCents('0'),0);assert.equal(api.priceCents('1000000'),100000000);
 for(const v of ['','-1','1.005','Infinity','1e3','1,000','1000000.01'])assert.throws(()=>api.priceCents(v));
});
test('price fields validated',()=>{
 assert.deepEqual(api.priceRecord({name:'  Tinteggiatura ',trade:'Imbiancatura',unit:'m²',price:'12,50'}),{name:'Tinteggiatura',trade:'Imbiancatura',unit:'m²',unit_price_cents:1250});
 for(const input of [{name:''},{trade:'Other'},{unit:''},{unit:'__custom__'}])assert.throws(()=>api.priceRecord({name:'P',trade:'Imbiancatura',unit:'m²',price:'1',...input}));
});
test('match requires exact trade/name/unit and active price',()=>{
 assert.equal(api.exactPriceMatch(rows,'Imbiancatura',' TINTEGGIATURA PARETI ','M²').id,'p1');
 assert.equal(api.exactPriceMatch(rows,'Piastrelle','Tinteggiatura pareti','m²'),undefined);
 assert.equal(api.exactPriceMatch(rows,'Imbiancatura','Tinteggiatura pareti','a corpo'),undefined);
 assert.equal(api.exactPriceMatch(rows,'Imbiancatura','Tinteggiatura soffitti','m²'),undefined);
});
test('search filters archived entries and supports category and multi-word search',()=>{
 assert.deepEqual(api.catalogResults(rows,'pareti tinc'),[]);
 assert.deepEqual(api.catalogResults(rows,'pareti tinteggiatura').map(x=>x.id),['p1']);
 assert.deepEqual(api.catalogResults(rows,'','Piastrelle').map(x=>x.id),['p3']);
 assert.equal(api.catalogResults(rows,'','',false).length,3);
});
test('quote price is a snapshot, quantity is never invented',()=>{
 const p={...rows[0]},line=api.catalogLine(p);p.unit_price_cents=9999;
 assert.deepEqual(line,{name:'Tinteggiatura pareti',unit:'m²',quantity:'',unit_price:12.5});
});
test('apply matching prices preserves entered quantities and prices',()=>{
 const make=(name,unit,price,qty)=>{const priceField={value:price};return {priceField,qty,querySelector:s=>s==='.lprice'?priceField:{value:name},unit}};
 const a=make('Tinteggiatura pareti','m²','','15'),b=make('Tinteggiatura pareti','m²','99','2'),c=make('Posa piastrelle','m²','','3'),msg={textContent:''};
 let calculation=0;const api2=new Function('prices','canFinance','$','val','itemUnit','calc',section+';return {applyCatalogMatches}')(rows,()=>true,id=>id==='lines'?{children:[a,b,c]}:msg,()=> 'Imbiancatura',row=>row.unit,()=>calculation++);
 api2.applyCatalogMatches();assert.equal(a.priceField.value,'12.50');assert.equal(a.qty,'15');assert.equal(b.priceField.value,'99');assert.equal(c.priceField.value,'');assert.equal(calculation,1);
});
