// Estatística descritiva para uma lista de valores (por exemplo, o número de
// seguidores de cada estudante). Cada função corresponde a uma fórmula.

// Ordena os valores do menor para o maior, sem alterar a lista original.
function ordenar(valores) {
  return [...valores].sort((a, b) => a - b);
}

// Tabela de frequências: para cada valor diferente (x), a frequência absoluta
// (quantas vezes aparece), a frequência relativa (absoluta / total) e a
// frequência acumulada (soma das absolutas até esse valor).
function tabelaDeFrequencias(valores) {
  const total = valores.length;
  const contagemPorValor = {};
  for (const valor of valores) {
    contagemPorValor[valor] = (contagemPorValor[valor] || 0) + 1;
  }

  const valoresDiferentes = ordenar(Object.keys(contagemPorValor).map(Number));
  const tabela = [];
  let acumulada = 0;
  for (const valor of valoresDiferentes) {
    const absoluta = contagemPorValor[valor];
    acumulada += absoluta;
    tabela.push({
      valor,
      absoluta,
      relativa: absoluta / total,
      acumulada,
    });
  }
  return tabela;
}

// Média: soma de todos os valores a dividir pelo número de valores.
function media(valores) {
  let soma = 0;
  for (const valor of valores) {
    soma += valor;
  }
  return soma / valores.length;
}

// Mediana: o valor do meio com os valores ordenados. Se o número de valores
// for par, é a média dos dois valores do meio.
function mediana(valores) {
  const ordenados = ordenar(valores);
  const meio = Math.floor(ordenados.length / 2);
  if (ordenados.length % 2 === 1) {
    return ordenados[meio];
  }
  return (ordenados[meio - 1] + ordenados[meio]) / 2;
}

// Moda: o valor com a maior frequência absoluta na tabela de frequências.
function moda(tabela) {
  let linhaMaisFrequente = tabela[0];
  for (const linha of tabela) {
    if (linha.absoluta > linhaMaisFrequente.absoluta) {
      linhaMaisFrequente = linha;
    }
  }
  return linhaMaisFrequente.valor;
}

// Variância: para cada valor, (valor - média)² vezes a frequência absoluta;
// soma tudo e divide pelo número de valores.
function variancia(tabela, total) {
  let somaDosValores = 0;
  for (const linha of tabela) {
    somaDosValores += linha.valor * linha.absoluta;
  }
  const mediaDosValores = somaDosValores / total;

  let somaDosQuadrados = 0;
  for (const linha of tabela) {
    somaDosQuadrados += linha.absoluta * (linha.valor - mediaDosValores) ** 2;
  }
  return somaDosQuadrados / total;
}

// Desvio-padrão: raiz quadrada da variância.
function desvioPadrao(varianciaDosValores) {
  return Math.sqrt(varianciaDosValores);
}

// Quartil (1.º, 2.º ou 3.º): o valor que fica a 1/4, 2/4 ou 3/4 da lista
// ordenada. A posição é (numero / 4) × (total - 1); se cair entre dois
// valores, faz a interpolação entre eles.
function quartil(valores, numero) {
  const ordenados = ordenar(valores);
  const posicao = (numero / 4) * (ordenados.length - 1);
  const posicaoAbaixo = Math.floor(posicao);
  const parteDecimal = posicao - posicaoAbaixo;

  if (posicaoAbaixo + 1 >= ordenados.length) {
    return ordenados[posicaoAbaixo];
  }
  const valorAbaixo = ordenados[posicaoAbaixo];
  const valorAcima = ordenados[posicaoAbaixo + 1];
  return valorAbaixo + parteDecimal * (valorAcima - valorAbaixo);
}

// Limite acima do qual um valor é atípico: Q3 + 1,5 × (Q3 - Q1).
function limiteDeValoresAtipicos(primeiroQuartil, terceiroQuartil) {
  const amplitudeInterquartil = terceiroQuartil - primeiroQuartil;
  return terceiroQuartil + 1.5 * amplitudeInterquartil;
}

module.exports = {
  tabelaDeFrequencias,
  media,
  mediana,
  moda,
  variancia,
  desvioPadrao,
  quartil,
  limiteDeValoresAtipicos,
};
