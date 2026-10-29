

/// Harga satu petunjuk trivia.
const int kHintCost = 3;

/// Dasar harga Visa Cepat.
const int kVisaBaseCost = 50;

/// Harga Visa Cepat sebuah negara: [kVisaBaseCost] x tingkat kesulitan (1..3).
int visaCostFor(int difficulty) => kVisaBaseCost * difficulty;