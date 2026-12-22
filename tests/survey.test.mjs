import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const html=readFileSync(new URL('../pilot.html',import.meta.url),'utf8');
const script=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const section=script.slice(script.indexOf('function surveyDimension'),script.indexOf('function jobEdit'));
const api=new Function('trades',section+';return {surveyDimension,surveyRoom,measuredAreas,surveyQuoteSeed,surveyMeasurementOptions}')(['Ristrutturazioni','Idraulica']);
test('browser script parses',()=>assert.doesNotThrow(()=>new Function(script)));
test('Italian decimal input and optional dimensions',()=>{
 assert.equal(api.surveyDimension('2,5'),2.5);
 assert.equal(api.surveyDimension(''),null);
 assert.equal(api.surveyRoom({name:'',length:'',width:'',height:''}),null);
 for(const value of ['-1','0','NaN','1001','Infinity'])assert.throws(()=>api.surveyDimension(value));
});
test('rectangular areas use real measures only',()=>{
 assert.deepEqual(api.measuredAreas({length:2.5,width:2,height:2.7}),{floor:5,walls:24.3});
 assert.deepEqual(api.measuredAreas({length:2.5,width:null,height:2.7}),{floor:null,walls:null});
 assert.deepEqual(api.measuredAreas({length:2.5,width:2,height:null}),{floor:5,walls:null});
});
const job={id:'j1',client_id:'c1',kind:'sopralluogo',notes:'internal',survey:{address:'A',trade:'Idraulica',work:'Rifacimento bagno',rooms:[{name:'Bagno',length:2.5,width:2,height:2.7}]}};
test('quote is a draft with customer and requested work, not internal notes or invented prices',()=>{
 assert.deepEqual(api.surveyQuoteSeed(job,{id:'c1',details:{address:'B'}}),{client_id:'c1',survey_id:'j1',items:[],status:'draft',details:{address:'A',description:'Rifacimento bagno',trade:'Idraulica'}});
 assert.throws(()=>api.surveyQuoteSeed(job,{id:'c2'}));
 const options=api.surveyMeasurementOptions(job);
 assert.deepEqual(options.map(x=>[x.quantity,x.unit]),[[5,'m²'],[24.3,'m²']]);
 assert.ok(options.every(x=>!('unit_price' in x)));
});