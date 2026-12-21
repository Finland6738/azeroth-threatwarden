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

	-- 0.23.0
	N0_23_0_FEATURES_T = "Um interruptor por função",
	N0_23_0_FEATURES_L = "Desligue o que não usa: nada do que você salvou se perde.",
	N0_23_0_FEATURES_W = "Cada função tem seu interruptor. Uma desligada não desenha nada nem gasta tempo. O que você salvou fica.",
	N0_23_0_FEATURES_1 = "Abra a janela de ajustes e depois a página Funções.",
	N0_23_0_FEATURES_2 = "Desligue uma função com o interruptor e ligue de novo quando quiser.",
	N0_23_0_FEATURES_3 = "Um interruptor esmaecido diz por que não pode ser usado.",
	N0_23_0_ANNOUNCE_T = "Aviso de CC",
	N0_23_0_ANNOUNCE_L = "Opcional: fica desligado até você ligar.",
	N0_23_0_ANNOUNCE_W = "Uma mensagem no chat do grupo ou raide para cada CC que você sofre, se o jogo avisar o addon. Os outros a leem.",
	N0_23_0_ANNOUNCE_1 = "Marque «Avisar meu grupo quando eu sofrer um CC».",
	N0_23_0_ANNOUNCE_2 = "Escolha o canal: «Grupo ou raide» ou «Dizer» (só em instâncias).",
	N0_23_0_ANNOUNCE_3 = "Mais detalhes são acrescentados só onde o jogo permite ler.",
	N0_23_0_POOL_T = "Aviso: dano sob seus pés",
	N0_23_0_POOL_L = "Desligado até você ligar. Um palpite, não uma detecção.",
} end)
