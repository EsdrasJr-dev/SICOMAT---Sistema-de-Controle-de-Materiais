package br.com.sicomat.estoque.infrastructure.persistence;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "material")
public class MaterialJpaEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 80)
    private String setor;

    @Column(nullable = false, length = 40)
    private String codigo;

    @Column(nullable = false, length = 120)
    private String nome;

    @Column(nullable = false, length = 80)
    private String secao = "";

    @Column(name = "quantidade_minima", nullable = false)
    private int quantidadeMinima;

    @Column(nullable = false)
    private boolean ativo = true;

    protected MaterialJpaEntity() {
    }

    public MaterialJpaEntity(String setor, String codigo, String nome) {
        this(setor, codigo, nome, "", 0);
    }

    public MaterialJpaEntity(String setor, String codigo, String nome, String secao, int quantidadeMinima) {
        this.setor = setor;
        this.codigo = codigo;
        this.nome = nome;
        this.secao = secao == null ? "" : secao;
        this.quantidadeMinima = quantidadeMinima;
        this.ativo = true;
    }

    public Long getId() { return id; }
    public String getSetor() { return setor; }
    public String getCodigo() { return codigo; }
    public String getNome() { return nome; }
    public String getSecao() { return secao; }
    public int getQuantidadeMinima() { return quantidadeMinima; }
    public boolean isAtivo() { return ativo; }

    public void editar(String codigo, String nome, String secao, int quantidadeMinima) {
        if (!ativo) throw new IllegalStateException("Não é possível editar um material inativo.");
        this.codigo = codigo;
        this.nome = nome;
        this.secao = secao == null ? "" : secao;
        this.quantidadeMinima = quantidadeMinima;
    }

    public void inativar() { ativo = false; }
}
