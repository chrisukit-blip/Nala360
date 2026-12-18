// Nala 360: browser data adapter. Inject an initialized Supabase client.
// No secret keys or service_role credentials belong in this module.
export const SECTORS = Object.freeze(['edilizia','eventi','formazione']);
const STATUSES = new Set(['draft','sent','accepted','rejected']);
const clean = value => String(value ?? '').trim();
const obj = value => value && typeof value === 'object' && !Array.isArray(value) ? value : {};
const unpack = ({data,error}) => { if(error) throw new Error(error.message || 'Operazione non riuscita'); return data; };
const required = (v,label) => {const s=clean(v);if(!s) throw new Error(label+' obbligatorio');return s;};
export function normalizeItems(items){
  if(!Array.isArray(items) || !items.length) throw new Error('Aggiungi almeno una voce');
  return items.map(({name,quantity,unit_price})=>{
    const q=Number(quantity), p=Number(unit_price);
    if(!Number.isFinite(q)||q<=0||!Number.isFinite(p)||p<0) throw new Error('Quantità o prezzo non validi');
    return {name:required(name,'Descrizione'),quantity:q,unit_price:Math.round(p*100)/100};
  });
}
export function quoteTotal(items){
  return normalizeItems(items).reduce((cents,line)=>cents+Math.round(line.quantity*Math.round(line.unit_price*100)),0)/100;
}
export function createNalaData(client) {
  async function userId(){
    const {user}=unpack(await client.auth.getUser());
    if(!user?.id) throw new Error('Accedi per continuare');
    return user.id;
  }
  async function list(table){
    const uid=await userId();
    return unpack(await client.from(table).select('*').eq('user_id',uid).order('created_at',{ascending:false}));
  }
  async function save(table,record,id){
    const uid=await userId();
    const row={...record,user_id:uid};
    const q=client.from(table);
    const result=id?q.update(row).eq('id',id).eq('user_id',uid):q.insert(row);
    return unpack(await result.select('*').single());
  }
  async function remove(table,id){
    const uid=await userId();
    return unpack(await client.from(table).delete().eq('id',required(id,'Identificativo')).eq('user_id',uid).select('id').single());
  }
  return Object.freeze({
    async signIn(email,password){return unpack(await client.auth.signInWithPassword({email:required(email,'Email'),password}));},
    async signUp(email,password){
      if(typeof password!=='string'||password.length<12) throw new Error('Usa almeno 12 caratteri');
      return unpack(await client.auth.signUp({email:required(email,'Email'),password}));
    },
    async signOut(){return unpack(await client.auth.signOut());},
    async getProfile(){
      const uid=await userId();
      return unpack(await client.from('profiles').select('*').eq('user_id',uid).maybeSingle());
    },
    async saveProfile(input){
      const uid=await userId();
      return unpack(await client.from('profiles').upsert({user_id:uid,business_name:required(input.business_name,'Attività'),details:obj(input.details)},{onConflict:'user_id'}).select('*').single());
    },
    listClients(){return list('clients');},
    saveClient(input,id){return save('clients',{name:required(input.name,'Nome cliente'),details:obj(input.details)},id);},
    deleteClient(id){return remove('clients',id);},
    listQuotes(){return list('quotes');},
    saveQuote(input,id){
      if(!SECTORS.includes(input.sector)) throw new Error('Settore non supportato');
      const status=input.status||'draft';
      if(!STATUSES.has(status)) throw new Error('Stato non valido');
      return save('quotes',{sector:input.sector,client_name:required(input.client_name,'Cliente'),status,details:obj(input.details),items:normalizeItems(input.items)},id);
    },
    deleteQuote(id){return remove('quotes',id);}
  });
}
