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

	-- 1.0.0
	N1_0_0_V1_T = "Versão 1.0.0: todas as funções",
	N1_0_0_V1_L = "Cada função está no addon. Algumas ainda não foram testadas no jogo.",
	N1_0_0_TIMETOPULL_T = "Tempo até o pull, no Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Uma previsão: quando um mob pode trocar de mãos, até 10 s.",
	N1_0_0_PREAGGRO_T = "Contar inimigos antes de um pull",
	N1_0_0_PREAGGRO_L = "Um palpite, desligado até você ligar no Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Sinal: pode fugir",
	N1_0_0_COACHFLEE_L = "Em silêncio por enquanto: espera um teste no jogo.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Novidades após uma atualização",
	N0_24_0_NEWS_L = "Aparece uma vez após atualizar, em um momento tranquilo.",
	N0_24_0_NEWS_W = "Após uma atualização, uma janela mostra o que mudou. Ela abre uma vez, nunca em combate nem em uma instância.",
	N0_24_0_NEWS_1 = "Leia o resumo e clique em um item para ver mais.",
	N0_24_0_NEWS_2 = "Abra de novo com o botão Novidades da página Info.",
	N0_24_0_NEWS_3 = "Desative com o interruptor na página Funções.",
	N0_24_0_GROUPPLACE_T = "Distância do grupo: escolha o lugar",
	N0_24_0_GROUPPLACE_L = "Agora na barra de recursos; ou abaixo, ou no canto superior direito.",
	N0_24_0_PLATESCALE_T = "Tamanho livre das placas",
	N0_24_0_PLATESCALE_L = "Da metade ao dobro, no cartão Plateswarden.",
	N0_24_0_LEVELS_T = "Níveis dos inimigos coloridos, como no WoW",
	N0_24_0_LEVELS_L = "Cinza, verde, amarelo, laranja, vermelho e roxo no topo.",

	-- 0.23.1
	N0_23_1_TICKS_T = "As atualizações voltaram a funcionar",
	N0_23_1_TICKS_L = "Plateswarden, a proximidade e as gravações voltam a se atualizar.",
	N0_23_1_PLATES_T = "Plateswarden: emblema e marcadores",
	N0_23_1_PLATES_L = "Emblema redondo, disco sobre as barras e marcadores de raide de volta.",
	N0_23_1_FONTS_T = "As fontes do addon",
	N0_23_1_FONTS_L = "Agora carregam: nomes em coreano e chinês devem aparecer.",
	N0_23_1_LASTFIGHT_T = "O último combate permanece",
	N0_23_1_LASTFIGHT_L = "As janelas mantêm seus dados até o próximo combate começar.",

} end)
