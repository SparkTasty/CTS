// CTS API — customer uploads go to Supabase Storage + database, admin reads them.
// Fill config after Supabase project is created (Project Settings > API).
window.CTS_CONFIG={supabaseUrl:"https://jtzlsuqlybhagbqdpurk.supabase.co",supabaseAnonKey:"sb_publishable_GQi8M--S-5ym9Oa9SgJQIg_jqduGY_z"}; // anon/publishable key only, never service-role
window.CTS_API={
 ready(){return !!(window.CTS_CONFIG.supabaseUrl&&window.CTS_CONFIG.supabaseAnonKey&&window.supabase);},
 client(){return window.supabase.createClient(window.CTS_CONFIG.supabaseUrl,window.CTS_CONFIG.supabaseAnonKey);},
 async signIn(email){const{error}=await this.client().auth.signInWithOtp({email,options:{emailRedirectTo:location.href}});if(error)throw error;return 'Login link sent to '+email;},
 async me(){const{data}=await this.client().auth.getUser();return data.user;},
 // Customer A uploads a document -> stored under companies/<companyId>/... + row in documents table
 async uploadDocument(companyId,docType,file,month){
   const sb=this.client();const user=await this.me();if(!user)throw new Error('Please log in first');
   const path=`companies/${companyId}/${docType.replace(/[^a-z0-9]+/gi,'-')}/${Date.now()}-${file.name}`;
   const up=await sb.storage.from('documents').upload(path,file,{upsert:false});if(up.error)throw up.error;
   const{data,error}=await sb.from('documents').insert({company_id:companyId,uploaded_by:user.id,doc_type:docType,file_name:file.name,storage_path:path,month:month||null,status:'received'}).select().single();
   if(error)throw error;await this.notify('upload','New document upload',docType+': '+file.name);return data;},
 // Admin: list documents for a company / all companies
 async listDocuments(companyId){let q=this.client().from('documents').select('*,companies(legal_name)').order('created_at',{ascending:false});
   if(companyId)q=q.eq('company_id',companyId);const{data,error}=await q;if(error)throw error;return data;},
 async downloadUrl(storagePath){const{data,error}=await this.client().storage.from('documents').createSignedUrl(storagePath,3600);
   if(error)throw error;return data.signedUrl;},
 async myCompanies(){const{data,error}=await this.client().from('companies').select('*').order('created_at');if(error)throw error;return data;},
 async adminClients(){const{data,error}=await this.client().from('companies').select('*').order('created_at',{ascending:false});if(error)throw error;return data;}
};
CTS_API.listProducts=async function(){const{data,error}=await this.client().from('products').select('*').eq('active',true).order('sort');if(error)throw error;return data};
CTS_API.addProduct=async function(p){const{data,error}=await this.client().from('products').insert(p).select().single();if(error)throw error;return data};
CTS_API.buyProduct=async function(product,email,companyId){const{data,error}=await this.client().from('orders').insert({product_id:product.id,customer_email:email,company_id:companyId||null,amount:product.price,status:'unpaid'}).select().single();if(error)throw error;await this.notify('order','New order',product.name+' S$'+product.price+' by '+email);return data};
CTS_API.sendOffer=async function(o){const{data,error}=await this.client().from('product_offers').insert(o).select().single();if(error)throw error;return data};
CTS_API.myOffers=async function(email){const{data,error}=await this.client().from('product_offers').select('*,products(name,price,billing)').eq('email',email);if(error)throw error;return data};
CTS_API.logActivity=async function(action,detail){try{const u=await this.me();if(!u)return;await this.client().from('admin_activity').insert({user_id:u.id,email:u.email,action,detail:detail||''});}catch(e){}};
CTS_API.heartbeat=async function(){try{const u=await this.me();if(!u)return;await this.client().from('admin_presence').upsert({user_id:u.id,email:u.email,last_seen:new Date().toISOString(),page:location.pathname});}catch(e){}};
CTS_API.adminOversight=async function(){const sb=this.client();const p=await sb.from('admin_presence').select('*').order('last_seen',{ascending:false});const a=await sb.from('admin_activity').select('*').order('created_at',{ascending:false}).limit(100);if(p.error)throw p.error;if(a.error)throw a.error;return{presence:p.data,activity:a.data}};
CTS_API.notify=async function(type,title,detail,email){try{await this.client().from('notifications').insert({type,title,detail,email:email||null,role:email?null:'master'});}catch(e){}};
CTS_API.notifications=async function(){const{data,error}=await this.client().from('notifications').select('*').order('created_at',{ascending:false}).limit(50);if(error)throw error;return data};
CTS_API.invoicePDF=function(o){const w=window.open('');const amt=Number(o.amount||o.price||0);const total=amt;
w.document.write(`<html><head><title>Invoice</title><style>body{font-family:Arial;padding:40px;color:#222}header{border-bottom:3px solid #2563eb;padding-bottom:16px}h1{color:#2563eb}table{width:100%;border-collapse:collapse;margin-top:24px}td,th{border:1px solid #ccc;padding:10px;text-align:left}.r{text-align:right}.paid{color:green;font-weight:bold}</style></head><body>
<header><h2>Cheng Tai Global Trading Pte Ltd</h2><div>UEN: 202608120C</div><div>Contact No: 9126 3923</div></header>
<h1>INVOICE</h1><p>Invoice No: INV-${String(o.id||'').slice(0,8).toUpperCase()}<br>Date: ${new Date().toLocaleDateString('en-SG')}<br>Bill to: ${o.customer_email||o.email||''}<br>Status: <span class="paid">${o.status||'Paid'}</span></p>
<table><tr><th>Description</th><th class="r">Amount (S$)</th></tr><tr><td>${o.description||o.product_name||'CTS service'}</td><td class="r">${amt.toFixed(2)}</td></tr>
<tr><th>Total</th><th class="r">S$${total.toFixed(2)}</th></tr></table>
<p>Thank you for your payment.</p><script>window.print()<\/script></body></html>`);w.document.close();};
CTS_API.createCompany=async function(c){const s=await CTS_API.client();const {data,error}=await s.from('companies').insert(c).select().single();if(error)throw error;await CTS_API.notify('order','New client assigned',c.legal_name+' · '+c.email);return data};
CTS_API.claimMyCompanies=async function(){const s=await CTS_API.client();const {data,error}=await s.rpc('claim_my_companies');if(error)throw error;return data};
