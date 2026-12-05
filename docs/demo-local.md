# Preparar uma demonstração local

O script `scripts/preparar-demo-local.ps1` cria dados fictícios pela API do SICOMAT, respeitando as permissões normais do sistema. Ele não apaga registros existentes e pode ser executado novamente para garantir que haja pelo menos dois itens disponíveis de cada material de demonstração.

## Antes de executar

1. Inicie o PostgreSQL local e a aplicação SICOMAT.
2. Confirme que `DB_URL` no `.env` aponta para `localhost`, `127.0.0.1` ou `::1`. O script recusa URLs de bancos remotos.
3. No PowerShell, a partir da raiz do projeto, execute:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\scripts\preparar-demo-local.ps1
   ```

4. Digite `DEMO` para confirmar e informe as credenciais atuais do Administrador do Sistema.

O script cria, no setor da conta administradora, uma conta de Administrador do Estoque, uma conta de Operador do Estoque, um recebedor, uma equipe, dois materiais e pelo menos dois patrimônios disponíveis por material. Se já existirem contas com as matrículas de demonstração, elas precisam estar ativas, ter perfil e setor esperados e usar a senha demonstrativa; o script não troca senhas nem reativa contas.

## Credenciais fictícias

| Perfil | Matrícula | Senha/PIN |
| --- | --- | --- |
| Administrador do Estoque | `DEMO-ESTOQUE` | `SicomatDemo2026!` |
| Operador do Estoque | `DEMO-OPERADOR` | `SicomatDemo2026!` |
| Recebedor | `REC-DEMO-01` | PIN `482913` |

Essas credenciais são públicas e devem ser usadas apenas em um banco local descartável. Não as use em rede, produção ou com dados reais.

## Fluxo sugerido para o vídeo

1. Entre como `DEMO-ESTOQUE` e mostre os materiais, patrimônios e equipe.
2. Saia e entre como `DEMO-OPERADOR`.
3. Crie um empenho para Alex Silva (Demonstração), selecione a Equipe Alfa (Demonstração) e um item disponível.
4. Confirme o empenho com o PIN `482913` e uma justificativa curta.
5. Registre a devolução do item e mostre o histórico ou o relatório.

O script prepara cadastros e estoque; empenho, confirmação e devolução são feitos na interface durante a gravação para demonstrar o fluxo real.
