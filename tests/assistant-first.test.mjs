import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const html=readFileSync(new URL('../pilot.html',import.meta.url),'utf8');
const source=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const part=source.slice(source.indexOf('function assistantIntent('),source.indexOf('function resetAssistant('));
const {assistantIntent,assistantPrice,assistantDate,assistantWorkText}=new Function(part+';return {assistantIntent,assistantPrice,assistantDate,assistantWorkText}')();
test('explicit quote intent outranks intervention noun; no finance actions for collaborators',()=>{
 assert.equal(assistantIntent('Devo fare un preventivo per un intervento al lavabo'),'quote');
 assert.equal(assistantIntent('Fissa un appuntamento'),'job');
 assert.equal(assistantIntent('Aggiungi un nuovo cliente'),'client');
 assert.equal(assistantIntent('Controlla incassi'),'payments');
 assert.equal(assistantIntent('preventivo',false),'');
 assert.equal(assistantIntent('non so cosa fare'),'');
});
test('price only accepts explicit nonnegative euro amounts or missing',()=>{
 assert.deepEqual(assistantPrice('90 euro'),{ok:true,value:90});
 assert.deepEqual(assistantPrice('€ 90,25'),{ok:true,value:90.25});
 assert.deepEqual(assistantPrice('da definire'),{ok:true,value:null});
 for(const v of ['90-100','forse 100','-50','NaN','99999999','10,123'])assert.equal(assistantPrice(v).ok,false);
});
test('appointment only accepts explicit date and time',()=>{
 assert.ok(assistantDate('2026-12-24T09:30'));
 for(const v of ['domani','2026-12-24','2026-99-99T99:99','2026-02-31T09:00'])assert.equal(assistantDate(v),null);
});
test('assistant is first navigation and creates no quote until editor save',()=>{
 assert.match(source,/home:assistantHome,today:home/);
 assert.match(source,/if\(s\.step!=="review"/);
 assert.match(source,/quoteEdit\("new",id\)/);
 assert.match(source,/if\(s\.mode==="quote"&&\(!canFinance\(\)\|\|!d\.proposal\)\)/);
 assert.match(source,/function clearDemo\(\)\{resetAssistant/);
});

test('removes only an explicit conversational command from the quote description',()=>{assert.equal(assistantWorkText('Nala, devo fare un preventivo per rifare un bagno di 6 metri quadrati.'),'Rifare un bagno di 6 metri quadrati.');assert.equal(assistantWorkText('Posa pavimento e materiale fornito dal cliente'),'Posa pavimento e materiale fornito dal cliente')});
