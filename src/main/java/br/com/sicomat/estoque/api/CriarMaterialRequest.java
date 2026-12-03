package br.com.sicomat.estoque.api;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;

public record CriarMaterialRequest(
        @NotBlank @Size(max = 120) String nome,
        @Min(0) int quantidadeMinima) {
}
