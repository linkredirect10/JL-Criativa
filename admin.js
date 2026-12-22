const STORAGE_KEY='jlcriativa_products_v1';
const categories=['Chaveiros e personalizados','Brinquedos e miniaturas','Fidget e sensoriais','Decoração e casa','Natal e datas comemorativas','Acessórios e utilidades'];
let products=[], currentUser=null;
const $=id=>document.getElementById(id);
const client=window.jlSupabase;
const escapeHtml=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function status(msg){$('authStatus').textContent=msg}
function adminMode(on){$('newBtn').disabled=!on;$('newBtn').style.opacity=on?1:.45}
async function refreshAuth(){
 const {data:{user}}=await client.auth.getUser(); currentUser=user;
 if(user){
  const {data,error}=await client.from('admin_users').select('user_id').eq('user_id',user.id).maybeSingle();
  if(error||!data){status('Este e-mail ainda não está autorizado como administrador. Confira o e-mail cadastrado na lista de autorização e crie/entre com a conta correta.');adminMode(false);return}
  status('Conectado como '+user.email+' — acesso administrativo autorizado.');
  $('logoutBtn').hidden=false;adminMode(true);await loadProducts();
 }else{status('Entre com seu e-mail e senha. O e-mail precisa estar autorizado como administrador.');$('logoutBtn').hidden=true;adminMode(false);$('productGrid').innerHTML='<div class="empty">Entre para gerenciar o catálogo.</div>'}
}
async function loadProducts(){
 const {data,error}=await client.from('products').select('*').order('id');
 if(error){status('Erro ao carregar catálogo: '+error.message);return}
 products=data||[];render();
}
function render(){
 $('totalCount').textContent=products.length;
 $('visibleCount').textContent=products.filter(p=>p.visible).length;
 $('customCount').textContent=products.filter(p=>p.customizable).length;
 const filter=$('categoryFilter').value,term=$('search').value.toLowerCase();
 const list=products.filter(p=>(!filter||p.category===filter)&&(`${p.name} ${p.description}`.toLowerCase().includes(term)));
 $('productGrid').innerHTML=list.map(p=>`<article class="product"><img src="${escapeHtml(p.image)}" alt=""><div class="info"><strong>${escapeHtml(p.name)}</strong><span class="meta">${escapeHtml(p.category)}</span><span class="pill ${p.customizable?'':'off'}">${p.customizable?'PERSONALIZÁVEL':'PADRÃO'}</span><span class="meta">${p.visible?'Visível na loja':'Oculto na loja'}</span><div class="actions"><button class="btn light" data-edit="${p.id}">Editar</button><button class="btn danger" data-delete="${p.id}">Excluir</button></div></div></article>`).join('')||'<div class="empty">Nenhum produto encontrado.</div>';
}
function fillCategories(){
 $('categoryFilter').innerHTML='<option value="">Todas as categorias</option>'+categories.map(c=>`<option>${escapeHtml(c)}</option>`).join('');
 $('categories').innerHTML=categories.map(c=>`<option value="${escapeHtml(c)}"></option>`).join('');
}
function openForm(p){
 $('productForm').reset();$('productId').value=p?.id??'';$('modalTitle').textContent=p?'Editar produto':'Novo produto';
 $('name').value=p?.name||'';$('category').value=p?.category||categories[0];$('price').value=p?.price??'';
 $('description').value=p?.description||'';$('imageUrl').value=p?.image||'';$('customizable').checked=!!p?.customizable;$('visible').checked=p?.visible!==false;
 $('preview').src=p?.image||'';$('modalBack').classList.add('show');
}
async function uploadImage(file){
 const ext=(file.name.split('.').pop()||'webp').toLowerCase().replace(/[^a-z0-9]/g,'')||'webp';
 const path=`${Date.now()}-${crypto.randomUUID()}.${ext}`;
 const {error}=await client.storage.from('product-images').upload(path,file,{upsert:false,contentType:file.type});
 if(error)throw error;
 const {data}=client.storage.from('product-images').getPublicUrl(path);
 return data.publicUrl;
}
$('loginBtn').onclick=async()=>{const {error}=await client.auth.signInWithPassword({email:$('authEmail').value.trim(),password:$('authPassword').value});if(error)status(error.message);else await refreshAuth()};
$('signupBtn').onclick=async()=>{const {data,error}=await client.auth.signUp({email:$('authEmail').value.trim(),password:$('authPassword').value});if(error){status(error.message);return}status(data.session?'Conta criada. Verificando autorização...':'Conta criada. Confirme o e-mail enviado pelo Supabase e depois entre.');await refreshAuth()};
$('logoutBtn').onclick=async()=>{await client.auth.signOut();await refreshAuth()};
$('newBtn').onclick=()=>openForm(null);$('cancelBtn').onclick=()=>$('modalBack').classList.remove('show');
$('search').oninput=render;$('categoryFilter').onchange=render;
$('productGrid').onclick=async e=>{
 const edit=e.target.closest('[data-edit]'),del=e.target.closest('[data-delete]');
 if(edit){openForm(products.find(p=>p.id===Number(edit.dataset.edit)));return}
 if(del){const p=products.find(p=>p.id===Number(del.dataset.delete));if(confirm(`Excluir "${p.name}"?`)){const {error}=await client.from('products').delete().eq('id',p.id);if(error)alert(error.message);else await loadProducts()}}
};
$('imageFile').onchange=()=>{const f=$('imageFile').files[0];if(f)$('preview').src=URL.createObjectURL(f)};
$('productForm').onsubmit=async e=>{
 e.preventDefault();const btn=e.submitter;btn.disabled=true;btn.textContent='Salvando...';
 try{
  let image=$('imageUrl').value.trim();const file=$('imageFile').files[0];if(file)image=await uploadImage(file);
  const id=$('productId').value?Number($('productId').value):Math.max(0,...products.map(p=>Number(p.id)))+1;
  const payload={id,name:$('name').value.trim(),category:$('category').value.trim(),description:$('description').value.trim(),customizable:$('customizable').checked,visible:$('visible').checked,image,price:$('price').value?Number($('price').value.replace(',','.')):null,updated_at:new Date().toISOString()};
  const {error}=await client.from('products').upsert(payload);
  if(error)throw error;$('modalBack').classList.remove('show');await loadProducts();
 }catch(err){alert('Não foi possível salvar: '+err.message)}finally{btn.disabled=false;btn.textContent='Salvar produto'}
};
$('exportBtn').onclick=()=>{const blob=new Blob([JSON.stringify(products,null,2)],{type:'application/json'});const a=document.createElement('a');a.href=URL.createObjectURL(blob);a.download='jl-criativa-catalogo.json';a.click();URL.revokeObjectURL(a.href)};
$('importFile').onchange=async e=>{const file=e.target.files[0];if(!file)return;try{const data=JSON.parse(await file.text());if(!Array.isArray(data))throw new Error('Formato inválido');for(const p of data){const {error}=await client.from('products').upsert({id:Number(p.id),name:p.name,category:p.category,description:p.description||'',customizable:!!p.customizable,visible:p.visible!==false,image:p.image||'',price:p.price??null});if(error)throw error}await loadProducts();alert('Catálogo importado.')}catch(err){alert(err.message)}e.target.value=''};
fillCategories();adminMode(false);refreshAuth();client.auth.onAuthStateChange(()=>setTimeout(refreshAuth,0));
