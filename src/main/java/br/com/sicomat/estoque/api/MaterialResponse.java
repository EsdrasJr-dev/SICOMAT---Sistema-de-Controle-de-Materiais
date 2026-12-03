package br.com.sicomat.estoque.api;

public record MaterialResponse(
        Long id,
        String codigo,
        String nome,
        boolean ativo,
        int quantidadeMinima,
        long quantidadeTotal,
        long quantidadeDisponivel) {
}
