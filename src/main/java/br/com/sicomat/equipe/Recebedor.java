package br.com.sicomat.equipe;

import br.com.sicomat.seguranca.CodificadorSenha;
import br.com.sicomat.seguranca.ControleTentativasAutenticacao;

public class Recebedor {

    private final String nome;
    private final String matricula;
    private String pinHash;
    private final ControleTentativasAutenticacao tentativasPin = new ControleTentativasAutenticacao();
    private boolean ativo = true;

    public Recebedor(String nome, String matricula, String pinHash) {
        this.nome = textoObrigatorio(nome, "nome");
        this.matricula = textoObrigatorio(matricula, "matrícula");
        if (!CodificadorSenha.formatoValido(pinHash)) {
            throw new IllegalArgumentException("O PIN deve ser armazenado em formato de hash PBKDF2 válido.");
        }
        this.pinHash = pinHash;
    }

    public String getNome() { return nome; }
    public String getMatricula() { return matricula; }
    public synchronized boolean isAtivo() { return ativo; }

    public synchronized boolean verificarPin(String pin) {
        if (!ativo) return false;
        tentativasPin.exigirTentativaPermitida();
        if (CodificadorSenha.verificar(pin, pinHash)) {
            tentativasPin.registrarSucesso();
            return true;
        }
        tentativasPin.registrarFalha();
        return false;
    }

    public synchronized void redefinirPin(String novoPin) {
        if (novoPin == null || novoPin.isBlank()) throw new IllegalArgumentException("O PIN não pode ficar vazio.");
        pinHash = CodificadorSenha.codificar(novoPin);
        tentativasPin.redefinir();
    }

    public synchronized void inativar() { ativo = false; }
    public synchronized void ativar() { ativo = true; }

    private static String textoObrigatorio(String valor, String campo) {
        if (valor == null || valor.isBlank()) throw new IllegalArgumentException("O campo " + campo + " é obrigatório.");
        return valor.trim();
    }
}
