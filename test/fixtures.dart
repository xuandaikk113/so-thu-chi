import 'package:so_thu_chi/models.dart';

final cats = {
  1: Category(id: 1, kind: Kind.expense, name: 'Ăn uống', icon: 'forkKnife', color: 0xFFFF7043, sortOrder: 0),
  2: Category(id: 2, kind: Kind.expense, name: 'Xăng xe', icon: 'gasPump', color: 0xFF42A5F5, sortOrder: 1),
  3: Category(id: 3, kind: Kind.income, name: 'Lương', icon: 'money', color: 0xFF66BB6A, sortOrder: 0),
  4: Category(id: 4, kind: Kind.expense, name: 'Cũ', icon: 'dotsThree', color: 0xFF90A4AE, sortOrder: 2, hidden: true),
};

int _next = 1;
Record rec(String note, int cat, int amount, String date) {
  final id = _next++;
  return Record(id: id, categoryId: cat, amount: amount, note: note, date: date, createdAt: id);
}
