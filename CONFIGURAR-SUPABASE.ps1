$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
Write-Host '=== Configuração automática JL Criativa + Supabase ===' -ForegroundColor Cyan
$email = Read-Host 'Digite o e-mail que será o administrador da JL Criativa'
if ($email -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$') { throw 'E-mail inválido.' }
$migration = Get-ChildItem '.\supabase\migrations\*.sql' | Select-Object -First 1
$content = Get-Content $migration.FullName -Raw -Encoding UTF8
$content = $content.Replace('__OWNER_EMAIL__', $email.ToLower())
Set-Content -Path $migration.FullName -Value $content -Encoding UTF8
Write-Host '1/3 - Vinculando ao projeto Supabase...' -ForegroundColor Yellow
npx supabase link --project-ref oimonrgsvzrpdayuxhnf
if ($LASTEXITCODE -ne 0) { throw 'Falha ao vincular. Execute novamente após conferir o login do Supabase CLI.' }
Write-Host '2/3 - Criando tabelas, políticas de segurança e bucket...' -ForegroundColor Yellow
npx supabase db push
if ($LASTEXITCODE -ne 0) { throw 'Falha ao aplicar migração. Verifique a senha do banco e tente novamente.' }
Write-Host '3/3 - Configuração do banco concluída.' -ForegroundColor Green
Write-Host ''
Write-Host 'Próximo passo: publique os arquivos deste diretório no GitHub Pages.' -ForegroundColor Cyan
Write-Host 'Depois abra /admin.html, crie a conta com o e-mail autorizado e confirme o e-mail se o Supabase solicitar.'
Write-Host 'A chave publishable está no supabase-config.js; nenhuma Secret key foi incluída.'
Read-Host 'Pressione Enter para fechar'
