/// "1 ficha", "2 fichas".
String contagem(int total, String singular, String plural) =>
    '$total ${total == 1 ? singular : plural}';
