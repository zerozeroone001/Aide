extension E1 on String {
  String a() => b();
}

extension E2 on String {
  String b() => 'ok';
}

void main() {
  print('x'.a());
}
