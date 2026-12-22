import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const html=readFileSync(new URL('../pilot.html',import.meta.url),'utf8');
const script=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const section=script.slice(script.indexOf('function validCalendarDate'),script.indexOf('const shortDate='));
function localDay(d){return [d.getFullYear(),String(d.getMonth()+1).padStart(2,'0'),String(d.getDate()).padStart(2,'0')].join('-')}
const {validCalendarDate,calendarDayPlus,paymentPlan,dayModel}=new Function('localDay',section+';return {validCalendarDate,calendarDayPlus,paymentPlan,dayModel}')(localDay);
const today='2026-12-22',now=new Date(2026,11,22,10,0);
const quote=(details={},status='accepted')=>({id:'q',status,items:[{name:'Lavoro',quantity:1,unit_price:1000}],details:{vat:0,...details}});
test('valid calendar dates, including month and leap boundaries',()=>{
 assert.equal(validCalendarDate('2026-02-29'),null);assert.equal(validCalendarDate('2028-02-29'),'2028-02-29');
 assert.equal(validCalendarDate('abc'),null);assert.equal(calendarDayPlus('2026-12-28',7),'2027-01-04');
});
test('only unpaid portion of deposit is overdue before final due date',()=>{
 const p=paymentPlan(quote({advance:300,advance_due:'2026-12-20',due:'2026-12-31',received:100}),today);
 assert.deepEqual(p,{state:'late',remaining:900,next:{kind:'acconto',date:'2026-12-20',amount:200}});
});
test('fully paid deposit leads to final due date, not duplicate amounts',()=>{
 const p=paymentPlan(quote({advance:300,advance_due:'2026-12-20',due:'2026-12-31',received:300}),today);
 assert.equal(p.state,'upcoming');assert.equal(p.next.kind,'saldo');assert.equal(p.next.amount,700);
});
test('final due today covers remaining balance once',()=>{
 const p=paymentPlan(quote({advance:300,advance_due:'2026-12-20',due:today,received:100}),today);
 assert.equal(p.state,'today');assert.equal(p.next.kind,'saldo');assert.equal(p.next.amount,900);
});
test('unknown tax and invalid amounts or dates must be reviewed, never chased',()=>{
 for(const d of [{vat:null},{vat:''},{vat:101},{received:-1},{received:2000},{advance:1500},{advance:300,advance_due:'2026-12-30',due:'2026-12-25'},{due:'2026-02-30'}])assert.equal(paymentPlan(quote(d),today).state,'review');
 assert.equal(paymentPlan(quote({vat:null}),today).remaining,null);
 assert.equal(paymentPlan(quote({vat:0,received:1000}),today).state,'paid');
 assert.equal(paymentPlan(quote({}),today).state,'unscheduled');
 assert.equal(paymentPlan(quote({},'sent'),today),null);
});
test('VAT and currency calculation derives cents from existing line items',()=>{
 const q={status:'accepted',items:[{quantity:2.5,unit_price:12.34}],details:{vat:22,received:0,due:today}};
 assert.equal(paymentPlan(q,today).remaining,37.64);
});
test('daily priorities use saved dates, exclude completed work and nonfinancial users',()=>{
 const jobs=[{id:'y',kind:'richiamo',due_at:new Date(2026,11,21,10).toISOString(),completed:false},{id:'t',due_at:now.toISOString(),completed:true},{id:'n',kind:'cantiere',due_at:new Date(2026,11,25,10).toISOString(),completed:false},{id:'f',due_at:new Date(2027,0,10,10).toISOString(),completed:false}];
 const qs=[{...quote({followup_due:today},'sent'),id:'sent1'},{...quote({},'sent'),id:'sent2'},quote({advance:300,advance_due:'2026-12-20',due:'2026-12-31',received:100}),{...quote({vat:null}),id:'tax'}];
 const m=dayModel(jobs,qs,true,now);assert.equal(m.late.length,1);assert.equal(m.callbacks.length,1);assert.equal(m.todayJobs.length,1);assert.equal(m.nextJobs.length,1);assert.equal(m.works.length,1);assert.equal(m.followups.length,2);assert.equal(m.quoteDue.length,1);assert.equal(m.totalDue,200);assert.equal(m.totalOpen,900);assert.equal(m.unscheduled.length,1);
 const limited=dayModel(jobs,qs,false,now);assert.deepEqual(limited.followups,[]);assert.deepEqual(limited.payments,[]);assert.equal(limited.totalOpen,0);assert.equal(limited.totalDue,0);
});
test('browser script parses',()=>assert.doesNotThrow(()=>new Function(script)));
