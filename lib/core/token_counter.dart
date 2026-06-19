class TokenCounter {
  static int countTokens(String text) {
    if (text.isEmpty) return 0;
    // Word-based heuristic: words * 1.3
    final words = text.split(RegExp(r'\s+')).length;
    return (words * 1.3).round();
  }

  static double estimateCost(String modelId, int inputTokens, int outputTokens) {
    final id = modelId.toLowerCase();
    
    double inputPricePerM = 1.0; // default $1.00 / M
    double outputPricePerM = 3.0; // default $3.00 / M

    if (id.contains('gpt-4o-mini')) {
      inputPricePerM = 0.15;
      outputPricePerM = 0.60;
    } else if (id.contains('gpt-4o')) {
      inputPricePerM = 2.50;
      outputPricePerM = 10.00;
    } else if (id.contains('gpt-3.5') || id.contains('gpt-3.5-turbo')) {
      inputPricePerM = 0.50;
      outputPricePerM = 1.50;
    } else if (id.contains('o1-mini')) {
      inputPricePerM = 1.10;
      outputPricePerM = 4.40;
    } else if (id.contains('o1-preview')) {
      inputPricePerM = 15.00;
      outputPricePerM = 60.00;
    } else if (id.contains('claude-3-5-sonnet') || id.contains('claude-3.5-sonnet') || id.contains('sonnet')) {
      inputPricePerM = 3.00;
      outputPricePerM = 15.00;
    } else if (id.contains('claude-3-5-haiku') || id.contains('claude-3.5-haiku') || id.contains('haiku')) {
      inputPricePerM = 0.80;
      outputPricePerM = 4.00;
    } else if (id.contains('claude-3-opus') || id.contains('opus')) {
      inputPricePerM = 15.00;
      outputPricePerM = 75.00;
    } else if (id.contains('gemini-1.5-flash') || id.contains('gemini-2.0-flash') || id.contains('flash')) {
      inputPricePerM = 0.075;
      outputPricePerM = 0.30;
    } else if (id.contains('gemini-1.5-pro') || id.contains('gemini-2.0-pro') || id.contains('pro')) {
      inputPricePerM = 1.25;
      outputPricePerM = 5.00;
    } else if (id.contains('deepseek-v3') || id.contains('deepseek-chat')) {
      inputPricePerM = 0.14;
      outputPricePerM = 0.28;
    } else if (id.contains('deepseek-r1')) {
      inputPricePerM = 0.55;
      outputPricePerM = 2.19;
    } else if (id.contains('llama-3.1-8b') || id.contains('llama-3-8b') || id.contains('8b')) {
      inputPricePerM = 0.05;
      outputPricePerM = 0.05;
    } else if (id.contains('llama-3.1-70b') || id.contains('llama-3-70b') || id.contains('70b')) {
      inputPricePerM = 0.52;
      outputPricePerM = 0.75;
    } else if (id.contains('llama-3.1-405b') || id.contains('405b')) {
      inputPricePerM = 2.66;
      outputPricePerM = 2.66;
    }

    final inputCost = (inputTokens / 1000000.0) * inputPricePerM;
    final outputCost = (outputTokens / 1000000.0) * outputPricePerM;
    return inputCost + outputCost;
  }
}
