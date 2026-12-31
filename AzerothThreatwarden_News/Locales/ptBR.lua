-- Portuguese news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("ptBR", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Novidades",
	NEWS_SUMMARY = "Resumo",
	NEWS_SKIPPED = "Versões puladas:",
	NEWS_OTHERS = "Outras versões:",
	NEWS_OPEN = "Abrir o ajuste",
	NEWS_TIP_CLOSE = "Fechar",
	NEWS_TIP_BACK = "Voltar",
	NEWS_TIP_NEXT = "Avançar",
	NEWS_TIP_DONE = "Concluir",

	-- 1.3.0
	N1_3_0_LEGEND_T = "Uma legenda no jogo",
	N1_3_0_LEGEND_L = "O que significa cada cor, ícone e marca.",
	N1_3_0_LEGEND_W = "Uma página dos Ajustes mostra cada um com um desenho, só para o que você ligou. Ainda não testado no jogo.",
	N1_3_0_LEGEND_1 = "Abra os Ajustes e depois a página Legenda.",
	N1_3_0_LEGEND_2 = "Ou digite /atw legend no chat.",
	N1_3_0_WARD_T = "Guarda, o estado do tanque",
	N1_3_0_WARD_L = "Segurar um inimigo sem ser tanque agora é Perigo.",
	N1_3_0_WARD_W = "Um tanque que segura um inimigo com margem lê Guarda em vez de Seguro, com um ímã e uma cor própria. Ainda não testado no jogo.",
	N1_3_0_WARD_1 = "Defina a função de tanque, ou segurar um inimigo é Perigo.",
	N1_3_0_WARD_2 = "Sozinho, segurar um inimigo é Perigo, sendo tanque ou não.",
	N1_3_0_WARD_3 = "Se o seu mascote o segura e o grupo não tem tanque, fica Seguro.",
	N1_3_0_PLATES_T = "As placas do addon continuam",
	N1_3_0_PLATES_L = "As do jogo não devem voltar no combate. Ainda não testado.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Os relatórios têm janela própria",
	N1_2_0_REPORTS_L = "O Monitor continua aberto ao lado. Cada luta é uma linha.",
	N1_2_0_REPORTS_W = "Suas lutas gravadas ficam em uma tabela, em uma janela ao lado do Monitor. A nova janela ainda não foi testada no jogo.",
	N1_2_0_REPORTS_1 = "Quatro ícones por linha: abrir, replay, exportar, excluir.",
	N1_2_0_REPORTS_2 = "Clique no nome de uma coluna para ordenar.",
	N1_2_0_REPORTS_3 = "Excluir tudo… remove cada gravação, após uma pergunta.",
	N1_2_0_ESC_T = "Esc fecha uma janela por vez",
	N1_2_0_ESC_L = "Primeiro a última aberta, não mais todas de uma vez.",
	N1_2_0_PLACES_T = "Analytics por lugar",
	N1_2_0_PLACES_L = "Se o jogo esconde os nomes dos inimigos, as lutas vão por lugar.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "A conjuração pode ser interrompida?",
	N1_1_0_CASTBAR_L = "Nas placas, uma cor e um símbolo mostram isso.",
	N1_1_0_CASTBAR_W = "A barra de conjuração das placas do Plateswarden diz isso com uma cor e um símbolo, se o jogo revelar. Ainda não testado no jogo.",
	N1_1_0_CASTBAR_1 = "Azul, uma mão: pode ser interrompida.",
	N1_1_0_CASTBAR_2 = "Amarela, um cronômetro: pode, mas sua habilidade não está pronta.",
	N1_1_0_CASTBAR_3 = "Cinza, um cadeado: não pode. Violeta, um ponto de interrogação: não se sabe.",
	N1_1_0_COACHMAY_T = "Interromper? quando ninguém sabe",
	N1_1_0_COACHMAY_L = "O Coach não diz mais que você pode quando não se sabe.",
	N1_1_0_TOOLTIPS_T = "Dicas nas cores do tema",
	N1_1_0_TOOLTIPS_L = "Todas as dicas do addon, também a do botão do minimapa.",

} end)
