-- Greek news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("elGR", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Νέα",
	NEWS_SUMMARY = "Σύνοψη",
	NEWS_SKIPPED = "Παραλειφθείσες εκδόσεις:",
	NEWS_OTHERS = "Άλλες εκδόσεις:",
	NEWS_OPEN = "Άνοιγμα της ρύθμισης",
	NEWS_TIP_CLOSE = "Κλείσιμο",
	NEWS_TIP_BACK = "Πίσω",
	NEWS_TIP_NEXT = "Επόμενο",
	NEWS_TIP_DONE = "Τέλος",

	-- 0.24.0
	N0_24_0_NEWS_T = "Νέα μετά από μια ενημέρωση",
	N0_24_0_NEWS_L = "Εμφανίζονται μία φορά μετά την ενημέρωση, σε ήρεμη στιγμή.",
	N0_24_0_NEWS_W = "Μετά από μια ενημέρωση, ένα παράθυρο σου λέει τι άλλαξε. Ανοίγει μία φορά, ποτέ σε μάχη ή σε instance.",
	N0_24_0_NEWS_1 = "Διάβασε τη σύνοψη και πάτα ένα στοιχείο για περισσότερα.",
	N0_24_0_NEWS_2 = "Άνοιξέ το ξανά με το κουμπί Νέα στη σελίδα Πληροφορίες.",
	N0_24_0_NEWS_3 = "Απενεργοποίησέ το με τον διακόπτη του στη σελίδα Λειτουργίες.",
	N0_24_0_GROUPPLACE_T = "Απόσταση ομάδας: διάλεξε θέση",
	N0_24_0_GROUPPLACE_L = "Τώρα στη γραμμή πόρων· ή κάτω, ή πάνω δεξιά.",
	N0_24_0_PLATESCALE_T = "Ελεύθερο μέγεθος πινακίδων",
	N0_24_0_PLATESCALE_L = "Από το μισό ως το διπλάσιο, στην κάρτα Plateswarden.",
	N0_24_0_LEVELS_T = "Επίπεδα εχθρών με χρώμα όπως στο WoW",
	N0_24_0_LEVELS_L = "Γκρι, πράσινο, κίτρινο, πορτοκαλί, κόκκινο και πάνω μωβ.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Οι ενημερώσεις δουλεύουν ξανά",
	N0_23_1_TICKS_L = "Το Plateswarden, η εγγύτητα και οι καταγραφές ενημερώνονται ξανά.",
	N0_23_1_PLATES_T = "Plateswarden: σήμα και σημάδια",
	N0_23_1_PLATES_L = "Στρογγυλό σήμα, δίσκος πάνω από τις μπάρες, τα σημάδια raid επέστρεψαν.",
	N0_23_1_FONTS_T = "Οι γραμματοσειρές του addon",
	N0_23_1_FONTS_L = "Τώρα φορτώνουν: τα ονόματα σε κορεατικά και κινεζικά πρέπει να φαίνονται.",
	N0_23_1_LASTFIGHT_T = "Η τελευταία μάχη μένει",
	N0_23_1_LASTFIGHT_L = "Τα παράθυρα κρατούν τα δεδομένα της μέχρι να αρχίσει η επόμενη.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Ένας διακόπτης για κάθε λειτουργία",
	N0_23_0_FEATURES_L = "Κλείσε ό,τι δεν χρησιμοποιείς: τίποτα από τα αποθηκευμένα δεν χάνεται.",
	N0_23_0_FEATURES_W = "Κάθε λειτουργία έχει τον διακόπτη της. Μια κλειστή δεν ζωγραφίζει τίποτα και δεν παίρνει χρόνο. Ό,τι αποθήκευσες μένει.",
	N0_23_0_FEATURES_1 = "Άνοιξε το παράθυρο ρυθμίσεων και μετά τη σελίδα Λειτουργίες.",
	N0_23_0_FEATURES_2 = "Κλείσε μια λειτουργία με τον διακόπτη της και άνοιξέ τη ξανά όποτε θες.",
	N0_23_0_FEATURES_3 = "Ένας θαμπός διακόπτης λέει γιατί δεν μπορεί να χρησιμοποιηθεί.",
	N0_23_0_ANNOUNCE_T = "Ανακοίνωση CC",
	N0_23_0_ANNOUNCE_L = "Προαιρετικό: μένει κλειστό μέχρι να το ενεργοποιήσεις.",
	N0_23_0_ANNOUNCE_W = "Ένα μήνυμα στο chat της ομάδας ή του raid για κάθε CC που δέχεσαι, αν το παιχνίδι το πει στο addon. Το διαβάζουν οι άλλοι.",
	N0_23_0_ANNOUNCE_1 = "Τσέκαρε «Να ενημερώνεται η ομάδα μου όταν είμαι υπό CC».",
	N0_23_0_ANNOUNCE_2 = "Διάλεξε το κανάλι: «Ομάδα ή raid» ή «Πες» (μόνο σε instances).",
	N0_23_0_ANNOUNCE_3 = "Περισσότερες λεπτομέρειες προστίθενται μόνο όπου το παιχνίδι τις αφήνει να διαβαστούν.",
	N0_23_0_POOL_T = "Προειδοποίηση: ζημιά κάτω από τα πόδια σου",
	N0_23_0_POOL_L = "Κλειστό μέχρι να το ενεργοποιήσεις. Εικασία, όχι ανίχνευση.",
} end)
