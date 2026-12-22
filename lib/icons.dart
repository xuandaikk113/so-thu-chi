import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import 'models.dart';

typedef _P = PhosphorIconsRegular;

/// Khóa được lưu trong cơ sở dữ liệu và file sao lưu: không đổi tên.
const Map<String, Map<String, IconData>> iconGroups = {
  'Ăn uống': {
    'forkKnife': _P.forkKnife, 'coffee': _P.coffee, 'bowlFood': _P.bowlFood, 'popcorn': _P.popcorn,
    'carrot': _P.carrot, 'cherries': _P.cherries, 'orange': _P.orange, 'pizza': _P.pizza,
    'hamburger': _P.hamburger, 'iceCream': _P.iceCream, 'cake': _P.cake, 'fish': _P.fish,
    'egg': _P.egg, 'beerBottle': _P.beerBottle, 'wine': _P.wine,
  },
  'Đi lại': {
    'bus': _P.bus, 'car': _P.car, 'gasPump': _P.gasPump, 'motorcycle': _P.motorcycle,
    'bicycle': _P.bicycle, 'taxi': _P.taxi, 'train': _P.train, 'airplane': _P.airplane,
    'boat': _P.boat, 'mapPin': _P.mapPin, 'suitcase': _P.suitcase, 'truck': _P.truck,
  },
  'Nhà cửa': {
    'house': _P.house, 'lightning': _P.lightning, 'drop': _P.drop, 'wifiHigh': _P.wifiHigh,
    'deviceMobile': _P.deviceMobile, 'couch': _P.couch, 'bed': _P.bed, 'lamp': _P.lamp,
    'wrench': _P.wrench, 'hammer': _P.hammer, 'plant': _P.plant, 'washingMachine': _P.washingMachine,
    'broom': _P.broom, 'key': _P.key,
  },
  'Mua sắm': {
    'shoppingCart': _P.shoppingCart, 'basket': _P.basket, 'bag': _P.bag, 'tShirt': _P.tShirt,
    'dress': _P.dress, 'sneaker': _P.sneaker, 'watch': _P.watch, 'sunglasses': _P.sunglasses,
    'package': _P.package, 'storefront': _P.storefront, 'laptop': _P.laptop, 'monitor': _P.monitor,
  },
  'Sức khỏe': {
    'heartbeat': _P.heartbeat, 'pill': _P.pill, 'firstAid': _P.firstAid, 'tooth': _P.tooth,
    'stethoscope': _P.stethoscope, 'barbell': _P.barbell, 'personSimpleRun': _P.personSimpleRun,
    'scissors': _P.scissors, 'flower': _P.flower,
  },
  'Học tập': {
    'graduationCap': _P.graduationCap, 'book': _P.book, 'bookOpen': _P.bookOpen, 'pencil': _P.pencil,
    'backpack': _P.backpack, 'calculator': _P.calculator, 'translate': _P.translate,
  },
  'Giải trí': {
    'gameController': _P.gameController, 'filmSlate': _P.filmSlate, 'musicNotes': _P.musicNotes,
    'ticket': _P.ticket, 'camera': _P.camera, 'soccerBall': _P.soccerBall, 'diceFive': _P.diceFive,
    'confetti': _P.confetti, 'television': _P.television, 'tent': _P.tent,
  },
  'Tài chính': {
    'money': _P.money, 'coins': _P.coins, 'chartLineUp': _P.chartLineUp, 'briefcase': _P.briefcase,
    'bank': _P.bank, 'creditCard': _P.creditCard, 'piggyBank': _P.piggyBank, 'wallet': _P.wallet,
    'receipt': _P.receipt, 'trophy': _P.trophy, 'handCoins': _P.handCoins, 'laptopWork': _P.desktop,
  },
  'Khác': {
    'gift': _P.gift, 'handHeart': _P.handHeart, 'users': _P.users, 'baby': _P.baby, 'dog': _P.dog,
    'cat': _P.cat, 'heart': _P.heart, 'star': _P.star, 'church': _P.church, 'phone': _P.phone,
    'dotsThree': _P.dotsThree,
  },
};

final _all = {for (final g in iconGroups.values) ...g};
IconData iconFor(String name) => _all[name] ?? _P.dotsThree;

/// 8 màu đầu là bộ đã kiểm tra cho người mù màu; giữ nguyên thứ tự.
const palette = [
  0xFFF47230, 0xFF257DE0, 0xFF00B894, 0xFFF2A600, 0xFFEE7FAC, 0xFF008A17, 0xFF6A4CE2, 0xFFEC4647, //
  0xFF8D6E63, 0xFF0097A7, 0xFFAB47BC, 0xFF5C6BC0, 0xFF7CB342, 0xFFC2185B, 0xFF29B6F6, 0xFF78909C,
];

const _expense = [
  ('Ăn uống', 'forkKnife', 0), ('Cà phê', 'coffee', 8), ('Đi chợ', 'basket', 5), ('Mua sắm', 'shoppingCart', 4), //
  ('Đi lại', 'bus', 1), ('Xăng xe', 'gasPump', 7), ('Nhà cửa', 'house', 6), ('Điện nước', 'lightning', 3),
  ('Điện thoại & mạng', 'deviceMobile', 9), ('Sức khỏe', 'heartbeat', 2), ('Làm đẹp', 'scissors', 13),
  ('Quần áo', 'tShirt', 10), ('Học tập', 'graduationCap', 11), ('Giải trí', 'gameController', 14),
  ('Thể thao', 'personSimpleRun', 12), ('Du lịch', 'airplane', 1), ('Con cái', 'baby', 3), ('Thú cưng', 'dog', 8),
  ('Quà tặng', 'gift', 7), ('Giao lưu', 'users', 6), ('Sửa chữa', 'wrench', 9), ('Khác', 'dotsThree', 15),
];
const _income = [
  ('Lương', 'money', 5), ('Thưởng', 'trophy', 3), ('Làm thêm', 'briefcase', 1), //
  ('Đầu tư', 'chartLineUp', 2), ('Quà tặng', 'gift', 7), ('Khác', 'dotsThree', 15),
];

List<Category> defaultCategories() => [
      for (final (kind, list) in [(Kind.expense, _expense), (Kind.income, _income)])
        for (final (i, (name, icon, color)) in list.indexed)
          Category(kind: kind, name: name, icon: icon, color: palette[color], sortOrder: i),
    ];
