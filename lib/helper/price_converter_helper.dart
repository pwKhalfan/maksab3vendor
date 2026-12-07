import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class PriceConverterHelper {
  /// Single source of truth for money decimals: the backend's `digit_after_decimal_point`.
  /// Falls back to 3 (Omani Rial, 1 OMR = 1000 baisa) when the config is not loaded yet.
  static int get decimalDigits {
    final SplashController? splashController = Get.isRegistered<SplashController>() ? Get.find<SplashController>() : null;
    return splashController?.configModel?.digitAfterDecimalPoint ?? 3;
  }

  /// Restricts a money input to digits, one decimal point and at most [decimalDigits] decimals.
  /// Deletions are always accepted so values loaded from the backend stay editable.
  static TextInputFormatter amountInputFormatter() {
    final RegExp regExp = RegExp(r'^\d*\.?\d{0,' '$decimalDigits' r'}$');
    return TextInputFormatter.withFunction((TextEditingValue oldValue, TextEditingValue newValue) {
      if(regExp.hasMatch(newValue.text) || newValue.text.length < oldValue.text.length) {
        return newValue;
      }
      return oldValue;
    });
  }

  static String convertPrice(double? price, {double? discount, String? discountType, int? asFixed}) {
    price ??= 0;
    if(discount != null && discountType != null){
      if(discountType == 'amount') {
        price = price! - discount;
      }else if(discountType == 'percent') {
        price = price! - ((discount / 100) * price);
      }
    }
    bool isRightSide = Get.find<SplashController>().configModel!.currencySymbolDirection == 'right';
    return '${isRightSide ? '' : '${Get.find<SplashController>().configModel!.currencySymbol!} '}'
        '${_groupThousands(price.toStringAsFixed(asFixed ?? decimalDigits))}'
        '${isRightSide ? ' ${Get.find<SplashController>().configModel!.currencySymbol!}' : ''}';
  }

  /// Plain (no symbol, no grouping) text for pre-filling a money input, rounded to [decimalDigits].
  static String amountToInputText(double? value) {
    return double.parse((value ?? 0).toStringAsFixed(decimalDigits)).toString();
  }

  /// Adds thousands separators to the integer part only, so the fraction is never split.
  static String _groupThousands(String fixed) {
    final int dotIndex = fixed.indexOf('.');
    final String integerPart = dotIndex == -1 ? fixed : fixed.substring(0, dotIndex);
    final String fractionPart = dotIndex == -1 ? '' : fixed.substring(dotIndex);
    return integerPart.replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},') + fractionPart;
  }

  static double? convertWithDiscount(double? price, double? discount, String? discountType) {
    if(discountType == 'amount') {
      price = price! - discount!;
    }else if(discountType == 'percent') {
      price = price! - ((discount! / 100) * price);
    }
    return price;
  }

  static double calculation(double amount, double? discount, String type, int quantity) {
    double calculatedAmount = 0;
    if(type == 'amount') {
      calculatedAmount = discount! * quantity;
    }else if(type == 'percent') {
      calculatedAmount = (discount! / 100) * (amount * quantity);
    }
    return calculatedAmount;
  }

  static String percentageCalculation(String price, String discount, String discountType) {
    return '$discount${discountType == 'percent' ? '%' : Get.find<SplashController>().configModel!.currencySymbol} OFF';
  }
}