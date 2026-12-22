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

const palette = [
  0xFFFF7043, 0xFF8D6E63, 0xFF66BB6A, 0xFFEC407A, 0xFF42A5F5, 0xFFEF5350, 0xFFFFA726, 0xFF26C6DA, //
  0xFF5C6BC0, 0xFF26A69A, 0xFFAB47BC, 0xFF7E57C2, 0xFFD4AC0D, 0xFF9CCC65, 0xFF29B6F6, 0xFF78909C,
];

const _expense = [
  ('Ăn uống', 'forkKnife', 0), ('Cà phê', 'coffee', 1), ('Đi chợ', 'basket', 2), ('Mua sắm', 'shoppingCart', 3), //
  ('Đi lại', 'bus', 4), ('Xăng xe', 'gasPump', 5), ('Nhà cửa', 'house', 6), ('Điện nước', 'lightning', 7),
  ('Điện thoại & mạng', 'deviceMobile', 8), ('Sức khỏe', 'heartbeat', 9), ('Làm đẹp', 'scissors', 10),
  ('Quần áo', 'tShirt', 11), ('Học tập', 'graduationCap', 12), ('Giải trí', 'gameController', 13),
  ('Thể thao', 'personSimpleRun', 14), ('Du lịch', 'airplane', 0), ('Con cái', 'baby', 6), ('Thú cưng', 'dog', 1),
  ('Quà tặng', 'gift', 3), ('Giao lưu', 'users', 4), ('Sửa chữa', 'wrench', 8), ('Khác', 'dotsThree', 15),
];
const _income = [
  ('Lương', 'money', 2), ('Thưởng', 'trophy', 6), ('Làm thêm', 'briefcase', 4), //
  ('Đầu tư', 'chartLineUp', 9), ('Quà tặng', 'gift', 3), ('Khác', 'dotsThree', 15),
];

List<Category> defaultCategories() => [
      for (final (kind, list) in [(Kind.expense, _expense), (Kind.income, _income)])
        for (final (i, (name, icon, color)) in list.indexed)
          Category(kind: kind, name: name, icon: icon, color: palette[color], sortOrder: i),
    ];
