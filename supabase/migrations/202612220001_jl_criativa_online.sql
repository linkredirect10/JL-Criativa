-- JL Criativa: catálogo online, administradores e armazenamento de imagens
create table if not exists public.admin_allowlist (
  email text primary key,
  created_at timestamptz not null default now()
);

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  created_at timestamptz not null default now()
);

create or replace function public.jl_is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.admin_users a
    where a.user_id = (select auth.uid())
  );
$$;

create or replace function public.jl_promote_allowlisted_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.email is not null and exists (
    select 1 from public.admin_allowlist l
    where lower(l.email) = lower(new.email)
  ) then
    insert into public.admin_users(user_id, email)
    values (new.id, lower(new.email))
    on conflict (user_id) do update set email = excluded.email;
  end if;
  return new;
end;
$$;

drop trigger if exists jl_auth_user_admin_bootstrap on auth.users;
create trigger jl_auth_user_admin_bootstrap
after insert or update of email on auth.users
for each row execute function public.jl_promote_allowlisted_user();

create table if not exists public.products (
  id bigint primary key,
  name text not null,
  category text not null,
  description text not null default '',
  customizable boolean not null default false,
  image text not null default '',
  visible boolean not null default true,
  price numeric(12,2),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.products enable row level security;
alter table public.admin_allowlist enable row level security;
alter table public.admin_users enable row level security;

drop policy if exists "Public can read visible products" on public.products;
create policy "Public can read visible products" on public.products
for select to anon, authenticated using (visible = true or public.jl_is_admin());

drop policy if exists "Admins can manage products" on public.products;
create policy "Admins can manage products" on public.products
for all to authenticated using (public.jl_is_admin()) with check (public.jl_is_admin());

drop policy if exists "Admins can read admin users" on public.admin_users;
create policy "Admins can read admin users" on public.admin_users
for select to authenticated using (public.jl_is_admin());

-- The allowlist itself is not readable or writable from the browser.
revoke all on public.admin_allowlist from anon, authenticated;
revoke all on public.admin_users from anon, authenticated;
grant select on public.admin_users to authenticated;
grant select on public.products to anon, authenticated;
grant insert, update, delete on public.products to authenticated;

insert into public.admin_allowlist(email) values ('link1redirecionar@gmail.com')
on conflict (email) do nothing;

-- Initial catalog: imported from the 104 products already prepared for the site.
insert into public.products(id,name,category,description,customizable,image,visible)
values
(1, 'Árvore de Natal personalizável', 'Natal e datas comemorativas', 'Enfeite natalino para decorar sua casa.', true, 'assets/products/p001.webp', true),
(2, 'Fidget de encaixe colorido', 'Fidget e sensoriais', 'Brinquedo sensorial para movimentar e brincar.', false, 'assets/products/p002.webp', true),
(4, 'Fidget flexível', 'Fidget e sensoriais', 'Peça flexível para aliviar o tédio e estimular as mãos.', false, 'assets/products/p004.webp', true),
(5, 'Cachorrinho decorativo', 'Brinquedos e miniaturas', 'Miniatura decorativa com visual divertido.', false, 'assets/products/p005.webp', true),
(6, 'Estrela-do-mar flexível', 'Brinquedos e miniaturas', 'Criatura marinha articulada para brincar e colecionar.', false, 'assets/products/p006.webp', true),
(7, 'Mini personagem articulado', 'Brinquedos e miniaturas', 'Miniatura articulada impressa em 3D.', false, 'assets/products/p007.webp', true),
(8, 'Personagem verde', 'Brinquedos e miniaturas', 'Miniatura colecionável impressa em 3D.', false, 'assets/products/p008.webp', true),
(9, 'Cúpula iluminada de Natal', 'Natal e datas comemorativas', 'Peça decorativa com efeito de iluminação.', false, 'assets/products/p009.webp', true),
(10, 'Dragão flexível', 'Brinquedos e miniaturas', 'Dragão articulado para brincar ou colecionar.', false, 'assets/products/p010.webp', true),
(11, 'Prato organizador colorido', 'Acessórios e utilidades', 'Peça multiuso para organizar pequenos objetos.', false, 'assets/products/p011.webp', true),
(12, 'Dupla natalina iluminada', 'Natal e datas comemorativas', 'Decoração natalina com efeito luminoso.', false, 'assets/products/p012.webp', true),
(13, 'Chaveiros fidget coloridos', 'Chaveiros e personalizados', 'Chaveiros divertidos que também funcionam como fidget.', true, 'assets/products/p013.webp', true),
(14, 'Dragão esqueleto flexível', 'Brinquedos e miniaturas', 'Modelo articulado com visual de esqueleto.', false, 'assets/products/p014.webp', true),
(15, 'Silhueta decorativa', 'Decoração e casa', 'Peça decorativa para parede ou ambiente.', false, 'assets/products/p015.webp', true),
(16, 'Kit fidget gamer', 'Fidget e sensoriais', 'Conjunto de pequenos brinquedos sensoriais.', false, 'assets/products/p016.webp', true),
(17, 'Luminária árvore', 'Natal e datas comemorativas', 'Árvore decorativa com iluminação.', false, 'assets/products/p017.webp', true),
(18, 'Flocos de neve decorativos', 'Natal e datas comemorativas', 'Enfeites de floco de neve para decoração.', false, 'assets/products/p018.webp', true),
(19, 'Peças decorativas minimalistas', 'Decoração e casa', 'Objetos decorativos com design delicado.', false, 'assets/products/p019.webp', true),
(20, 'Chaveiros com logotipo', 'Chaveiros e personalizados', 'Chaveiros com identidade visual. Podemos adaptar cores e arte.', true, 'assets/products/p020.webp', true),
(21, 'Enfeite natalino de parede', 'Natal e datas comemorativas', 'Decoração temática para a época de Natal.', false, 'assets/products/p021.webp', true),
(22, 'Árvores de Natal decorativas', 'Natal e datas comemorativas', 'Mini árvores para compor sua decoração natalina.', false, 'assets/products/p022.webp', true),
(23, 'Flocos de neve em conjunto', 'Natal e datas comemorativas', 'Conjunto de enfeites para árvore ou ambiente.', false, 'assets/products/p023.webp', true),
(24, 'Boneco de neve', 'Natal e datas comemorativas', 'Miniatura natalina para decoração.', false, 'assets/products/p024.webp', true),
(25, 'Enfeites de árvore coloridos', 'Natal e datas comemorativas', 'Enfeites para personalizar sua árvore de Natal.', true, 'assets/products/p025.webp', true),
(26, 'Mini árvores natalinas', 'Natal e datas comemorativas', 'Conjunto de árvores decorativas.', false, 'assets/products/p026.webp', true),
(27, 'Fidget estrela', 'Fidget e sensoriais', 'Peça sensorial em formato de estrela.', false, 'assets/products/p027.webp', true),
(28, 'Organizador de mesa', 'Acessórios e utilidades', 'Acessório funcional para organizar sua mesa.', false, 'assets/products/p028.webp', true),
(29, 'Dragão articulado laranja', 'Brinquedos e miniaturas', 'Dragão flexível articulado.', false, 'assets/products/p029.webp', true),
(30, 'Polvo articulado', 'Brinquedos e miniaturas', 'Mini polvo articulado e colorido.', false, 'assets/products/p030.webp', true),
(31, 'Peixes articulados', 'Brinquedos e miniaturas', 'Peixinhos articulados em diferentes cores.', false, 'assets/products/p031.webp', true),
(32, 'Lagarta flexível', 'Brinquedos e miniaturas', 'Criatura flexível para brincar e colecionar.', false, 'assets/products/p032.webp', true),
(33, 'Coleção de fidgets', 'Fidget e sensoriais', 'Vários modelos sensoriais em uma coleção.', false, 'assets/products/p033.webp', true),
(34, 'Fidget articulado comprido', 'Fidget e sensoriais', 'Peça articulada para movimentar com as mãos.', false, 'assets/products/p034.webp', true),
(35, 'Fidget estrela colorida', 'Fidget e sensoriais', 'Brinquedo sensorial em formato de estrela.', false, 'assets/products/p035.webp', true),
(36, 'Dragão articulado', 'Brinquedos e miniaturas', 'Mini dragão articulado.', false, 'assets/products/p036.webp', true),
(37, 'Mãos articuladas', 'Brinquedos e miniaturas', 'Miniaturas de mãos articuladas.', false, 'assets/products/p037.webp', true),
(38, 'Fidget de blocos', 'Fidget e sensoriais', 'Peças de encaixe e movimento para brincar.', false, 'assets/products/p038.webp', true),
(39, 'Luminária de cenário', 'Decoração e casa', 'Peça decorativa iluminada com efeito de cenário.', false, 'assets/products/p039.webp', true),
(40, 'Árvore luminosa de Natal', 'Natal e datas comemorativas', 'Enfeite iluminado para decoração natalina.', false, 'assets/products/p040.webp', true),
(41, 'Letreiro Feliz Natal', 'Natal e datas comemorativas', 'Letreiro decorativo para celebrar o Natal.', true, 'assets/products/p041.webp', true),
(42, 'Fidget geométrico', 'Fidget e sensoriais', 'Brinquedo sensorial de encaixe e movimento.', false, 'assets/products/p042.webp', true),
(43, 'Presépio iluminado', 'Natal e datas comemorativas', 'Peça natalina decorativa com iluminação.', false, 'assets/products/p043.webp', true),
(44, 'Esqueleto flexível', 'Brinquedos e miniaturas', 'Modelo articulado com visual de esqueleto.', false, 'assets/products/p044.webp', true),
(45, 'Vasos decorativos', 'Decoração e casa', 'Vasos com formas e texturas para decorar.', true, 'assets/products/p045.webp', true),
(46, 'Presépio em miniatura', 'Natal e datas comemorativas', 'Cena natalina decorativa.', false, 'assets/products/p046.webp', true),
(47, 'Presépio iluminado decorativo', 'Natal e datas comemorativas', 'Decoração natalina com iluminação.', false, 'assets/products/p047.webp', true),
(48, 'Cena natalina decorativa', 'Natal e datas comemorativas', 'Composição temática para decorar o ambiente.', false, 'assets/products/p048.webp', true),
(49, 'Duendes de Natal', 'Natal e datas comemorativas', 'Miniaturas de duendes para decoração.', false, 'assets/products/p049.webp', true),
(50, 'Árvores de Natal coloridas', 'Natal e datas comemorativas', 'Árvores decorativas em diferentes cores.', false, 'assets/products/p050.webp', true),
(51, 'Coleção de chaveiros articulados', 'Chaveiros e personalizados', 'Chaveiros articulados em vários modelos. Consulte opções de cores.', true, 'assets/products/p051.webp', true),
(52, 'Personagem colecionável', 'Brinquedos e miniaturas', 'Miniatura de personagem para colecionar.', false, 'assets/products/p052.webp', true),
(53, 'Boneco de neve decorativo', 'Natal e datas comemorativas', 'Miniatura natalina para decorar.', false, 'assets/products/p053.webp', true),
(54, 'Magic Spinner', 'Fidget e sensoriais', 'Brinquedo de equilíbrio e movimento.', false, 'assets/products/p054.webp', true),
(55, 'Ponteiras e acessórios para lápis', 'Acessórios e utilidades', 'Acessórios coloridos para lápis e materiais.', true, 'assets/products/p055.webp', true),
(57, 'Anjo iluminado', 'Natal e datas comemorativas', 'Peça decorativa iluminada com tema natalino.', false, 'assets/products/p057.webp', true),
(58, 'Enfeites natalinos variados', 'Natal e datas comemorativas', 'Modelos decorativos para árvore e ambiente.', true, 'assets/products/p058.webp', true),
(59, 'Peças geométricas Omnifold', 'Fidget e sensoriais', 'Brinquedo geométrico de dobrar e transformar.', false, 'assets/products/p059.webp', true),
(60, 'Dragão articulado colorido', 'Brinquedos e miniaturas', 'Dragão flexível para brincar e colecionar.', false, 'assets/products/p060.webp', true),
(61, 'Boneco articulado', 'Brinquedos e miniaturas', 'Figura articulada para brincar ou expor.', false, 'assets/products/p061.webp', true),
(62, 'Chaveiro jogo da velha', 'Chaveiros e personalizados', 'Chaveiro interativo em formato de jogo da velha.', true, 'assets/products/p062.webp', true),
(63, 'Relógio decorativo', 'Decoração e casa', 'Objeto decorativo funcional.', false, 'assets/products/p063.webp', true),
(64, 'Decoração natalina de porta', 'Natal e datas comemorativas', 'Peça para decorar portas e ambientes.', true, 'assets/products/p064.webp', true),
(65, 'Árvores decorativas', 'Natal e datas comemorativas', 'Conjunto de árvores em diferentes estilos.', false, 'assets/products/p065.webp', true),
(66, 'Guirlanda floral', 'Decoração e casa', 'Peça decorativa com flores em relevo.', true, 'assets/products/p066.webp', true),
(67, 'Peixes articulados coloridos', 'Brinquedos e miniaturas', 'Peixinhos flexíveis em cores variadas.', false, 'assets/products/p067.webp', true),
(68, 'Rena articulada', 'Natal e datas comemorativas', 'Mini rena articulada para decoração ou coleção.', false, 'assets/products/p068.webp', true),
(69, 'Aranha articulada', 'Brinquedos e miniaturas', 'Miniatura de aranha com pernas articuladas.', false, 'assets/products/p069.webp', true),
(70, 'Tartaruga articulada', 'Brinquedos e miniaturas', 'Mini tartaruga articulada.', false, 'assets/products/p070.webp', true),
(71, 'Fidget de blocos macios', 'Fidget e sensoriais', 'Peça sensorial para apertar e movimentar.', false, 'assets/products/p071.webp', true),
(72, 'Fidget sensorial pastel', 'Fidget e sensoriais', 'Brinquedo sensorial com cores suaves.', false, 'assets/products/p072.webp', true),
(73, 'Chaveiro porta-foto', 'Chaveiros e personalizados', 'Chaveiro com espaço para foto. Personalize com sua imagem.', true, 'assets/products/p073.webp', true),
(74, 'Dragão azul flexível', 'Brinquedos e miniaturas', 'Dragão articulado em tom azul.', false, 'assets/products/p074.webp', true),
(75, 'Aranha articulada colorida', 'Brinquedos e miniaturas', 'Miniatura articulada para brincar ou colecionar.', false, 'assets/products/p075.webp', true),
(77, 'Fidget espiral colorido', 'Fidget e sensoriais', 'Peça sensorial flexível e colorida.', false, 'assets/products/p077.webp', true),
(78, 'Chaveiros com letras', 'Chaveiros e personalizados', 'Chaveiros com letras e nomes. Escolha a escrita e as cores.', true, 'assets/products/p078.webp', true),
(79, 'Miniaturas Bao Buns', 'Brinquedos e miniaturas', 'Miniaturas divertidas de pãezinhos.', false, 'assets/products/p079.webp', true),
(80, 'Fidget pop colorido', 'Fidget e sensoriais', 'Brinquedo sensorial de apertar e soltar.', false, 'assets/products/p080.webp', true),
(82, 'Fidget multiformato', 'Fidget e sensoriais', 'Conjunto de peças sensoriais para movimentar.', false, 'assets/products/p082.webp', true),
(83, 'Esqueletos articulados', 'Brinquedos e miniaturas', 'Miniaturas articuladas em diferentes cores.', false, 'assets/products/p083.webp', true),
(84, 'Enfeites natalinos verdes', 'Natal e datas comemorativas', 'Decoração temática para árvore ou ambiente.', false, 'assets/products/p084.webp', true),
(86, 'Polvo articulado laranja', 'Brinquedos e miniaturas', 'Mini polvo articulado.', false, 'assets/products/p086.webp', true),
(88, 'Presépio decorativo', 'Natal e datas comemorativas', 'Cena natalina decorativa para o ambiente.', false, 'assets/products/p088.webp', true),
(89, 'Estrelas decorativas', 'Decoração e casa', 'Conjunto de peças geométricas para decorar.', false, 'assets/products/p089.webp', true),
(90, 'Dragão articulado multicolorido', 'Brinquedos e miniaturas', 'Modelo articulado em cores variadas.', false, 'assets/products/p090.webp', true),
(91, 'Suporte multiuso', 'Acessórios e utilidades', 'Acessório funcional para apoiar pequenos objetos.', false, 'assets/products/p091.webp', true),
(92, 'Crocodilo flexível', 'Brinquedos e miniaturas', 'Mini crocodilo articulado.', false, 'assets/products/p092.webp', true),
(93, 'Fidgets de encaixe', 'Fidget e sensoriais', 'Pequenas peças sensoriais em diferentes cores.', false, 'assets/products/p093.webp', true),
(94, 'Miniatura de super-herói', 'Brinquedos e miniaturas', 'Figura colecionável impressa em 3D.', false, 'assets/products/p094.webp', true),
(95, 'Papai Noel decorativo', 'Natal e datas comemorativas', 'Miniatura natalina para decorar.', false, 'assets/products/p095.webp', true),
(97, 'Gnomo de Natal', 'Natal e datas comemorativas', 'Peça decorativa temática.', false, 'assets/products/p097.webp', true),
(98, 'Canetas decoradas com flores', 'Acessórios e utilidades', 'Acessórios florais para deixar a escrita mais criativa.', true, 'assets/products/p098.webp', true),
(99, 'Mini animal articulado', 'Brinquedos e miniaturas', 'Miniatura divertida para brincar e colecionar.', false, 'assets/products/p099.webp', true),
(100, 'Árvores de Natal em miniatura', 'Natal e datas comemorativas', 'Conjunto de árvores para decoração.', false, 'assets/products/p100.webp', true),
(101, 'Presépio em arco', 'Natal e datas comemorativas', 'Peça decorativa com cena natalina.', false, 'assets/products/p101.webp', true),
(102, 'Fidget sensorial Twisty', 'Fidget e sensoriais', 'Peça sensorial flexível para movimentar.', false, 'assets/products/p102.webp', true),
(103, 'Corujinhas decorativas', 'Decoração e casa', 'Miniaturas decorativas em formato de coruja.', false, 'assets/products/p103.webp', true),
(105, 'Personagem verde articulado', 'Brinquedos e miniaturas', 'Miniatura articulada de personagem.', false, 'assets/products/p105.webp', true),
(106, 'Boneco de neve com gorro', 'Natal e datas comemorativas', 'Miniatura natalina decorativa.', false, 'assets/products/p106.webp', true),
(107, 'Fidget interativo', 'Fidget e sensoriais', 'Brinquedo sensorial com mecanismos de movimento.', false, 'assets/products/p107.webp', true),
(108, 'Árvores decorativas de Natal', 'Natal e datas comemorativas', 'Árvores em diferentes formatos e cores.', false, 'assets/products/p108.webp', true),
(109, 'Polvo articulado rosa', 'Brinquedos e miniaturas', 'Mini polvo articulado.', false, 'assets/products/p109.webp', true),
(110, 'Fidget pop sensorial', 'Fidget e sensoriais', 'Peças de apertar e movimentar.', false, 'assets/products/p110.webp', true),
(111, 'Presépio moderno', 'Natal e datas comemorativas', 'Peça decorativa para a época natalina.', false, 'assets/products/p111.webp', true),
(112, 'Fidget estrela colorido', 'Fidget e sensoriais', 'Peças sensoriais em formato de estrela.', false, 'assets/products/p112.webp', true)
on conflict (id) do nothing;

-- Product images are initially served from the site's assets folder.
-- New uploads are stored in this public bucket; only admins can upload/update/delete.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('product-images','product-images',true,10485760,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "Public read product images" on storage.objects;
create policy "Public read product images" on storage.objects
for select to anon, authenticated using (bucket_id = 'product-images');

drop policy if exists "Admins upload product images" on storage.objects;
create policy "Admins upload product images" on storage.objects
for insert to authenticated with check (bucket_id = 'product-images' and public.jl_is_admin());

drop policy if exists "Admins update product images" on storage.objects;
create policy "Admins update product images" on storage.objects
for update to authenticated using (bucket_id = 'product-images' and public.jl_is_admin())
with check (bucket_id = 'product-images' and public.jl_is_admin());

drop policy if exists "Admins delete product images" on storage.objects;
create policy "Admins delete product images" on storage.objects
for delete to authenticated using (bucket_id = 'product-images' and public.jl_is_admin());

