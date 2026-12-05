package br.com.sicomat.usuario;

import br.com.sicomat.equipe.Recebedor;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.List;
import java.util.Objects;

public class AdministradorSistema extends Usuario {

    private final String setor;
    private final List<Usuario> usuarios = new ArrayList<>();
    private final List<Recebedor> recebedores = new ArrayList<>();

    public AdministradorSistema(String nome, String matricula, String senhaHash, String setor) {
        this(nome, matricula, senhaHash, setor, Collections.emptyList());
    }

    /** Recebe as contas carregadas pelo repositório quando a aplicação tiver persistência. */
    public AdministradorSistema(String nome, String matricula, String senhaHash, String setor,
                                Collection<Usuario> usuariosExistentes) {
        super(nome, matricula, senhaHash);
        if (setor == null || setor.isBlank()) throw new IllegalArgumentException("O setor é obrigatório.");
        this.setor = setor.trim();
        usuarios.add(this);
        if (usuariosExistentes != null) {
            for (Usuario usuario : usuariosExistentes) {
                if (usuario != null && !usuarios.contains(usuario)) usuarios.add(usuario);
            }
        }
    }

    public String getSetor() { return setor; }

    public synchronized void cadastrarUsuario(Usuario usuario) {
        exigirAdministradorAtivo();
        if (!(usuario instanceof AdministradorEstoque) && !(usuario instanceof OperadorEstoque)) {
            throw new IllegalArgumentException("O administrador do sistema só pode cadastrar administrador ou operador do estoque.");
        }
        if (usuarios.stream().anyMatch(cadastrado -> cadastrado.getMatricula().equalsIgnoreCase(usuario.getMatricula()))) {
            throw new IllegalArgumentException("Já existe um usuário com essa matrícula.");
        }
        usuarios.add(usuario);
    }

    public synchronized void inativarUsuario(Usuario usuario) {
        exigirAdministradorAtivo();
        exigirUsuarioCadastrado(usuario);
        if (usuario instanceof AdministradorSistema) {
            throw new IllegalStateException("A conta única do administrador do sistema não pode ser inativada.");
        }
        usuario.inativar();
    }

    public synchronized void redefinirSenha(Usuario usuario, String novaSenha) {
        exigirAdministradorAtivo();
        exigirUsuarioCadastrado(usuario);
        usuario.redefinirSenha(novaSenha);
    }

    public synchronized List<Usuario> listarUsuarios() {
        return Collections.unmodifiableList(new ArrayList<>(usuarios));
    }

    public synchronized void cadastrarRecebedor(Recebedor recebedor) {
        exigirAdministradorAtivo();
        Objects.requireNonNull(recebedor, "O recebedor é obrigatório.");
        if (!recebedor.isAtivo()) throw new IllegalArgumentException("Não é possível cadastrar um recebedor inativo.");
        if (recebedores.stream().anyMatch(atual -> atual.getMatricula().equalsIgnoreCase(recebedor.getMatricula()))) {
            throw new IllegalArgumentException("Já existe recebedor com essa matrícula.");
        }
        recebedores.add(recebedor);
    }

    public synchronized List<Recebedor> listarRecebedores() {
        exigirAdministradorAtivo();
        return Collections.unmodifiableList(new ArrayList<>(recebedores));
    }

    public synchronized void inativarRecebedor(Recebedor recebedor) {
        exigirAdministradorAtivo();
        exigirRecebedorCadastrado(recebedor);
        recebedor.inativar();
    }

    public synchronized void redefinirPin(Recebedor recebedor, String novoPin) {
        exigirAdministradorAtivo();
        exigirRecebedorCadastrado(recebedor);
        if (novoPin == null || !novoPin.matches("\\d{6}")) {
            throw new IllegalArgumentException("O PIN deve conter seis dígitos.");
        }
        recebedor.redefinirPin(novoPin);
    }

    private void exigirAdministradorAtivo() {
        if (!isAtivo()) throw new IllegalStateException("A conta do administrador do sistema está inativa.");
    }

    private void exigirUsuarioCadastrado(Usuario usuario) {
        if (usuario == null || !usuarios.contains(usuario)) throw new IllegalArgumentException("O usuário não pertence a este cadastro.");
    }

    private void exigirRecebedorCadastrado(Recebedor recebedor) {
        if (recebedor == null || !recebedores.contains(recebedor)) {
            throw new IllegalArgumentException("O recebedor não pertence a este cadastro.");
        }
    }

    @Override public String getPerfil() { return "ADMINISTRADOR_SISTEMA"; }
    @Override public boolean podeGerenciarMaterial() { return false; }
    @Override public boolean podeRegistrarMovimentacao() { return false; }
}
