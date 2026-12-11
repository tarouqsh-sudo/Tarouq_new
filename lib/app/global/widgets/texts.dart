import 'package:flutter/cupertino.dart';

import '../../../core/styles/style.dart';

abstract class Texts {
  Texts._();

//Usage: Texts.headlineSmall('text');
  static xSmall(String text,
          {TextStyle? style,
          int? maxLines,
          Color? color,
          TextOverflow? overflow,
          TextAlign? textAlign,
          String? fontFamily}) =>
      Text(text,
          style: style ??
              Ts.bodySmall
                  .copyWith(color: color, fontSize: 13, fontFamily: fontFamily,letterSpacing: 0),
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign);

  static small(String text,
          {TextStyle? style,
          int? maxLines,
          Color? color,
          TextOverflow? overflow,
          TextAlign? textAlign,
          String? fontFamily}) =>
      Text(text,
          style: style ??
              Ts.bodySmall.copyWith(color: color, fontFamily: fontFamily,letterSpacing: 0),
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign);

  static medium(String text,
          {TextStyle? style,
          int? maxLines,
          Color? color,
          TextOverflow? overflow,
          TextAlign? textAlign,
          String? fontFamily}) =>
      Text(
        text,
        style: style ??
            Ts.bodyMedium.copyWith(color: color, fontFamily: fontFamily,letterSpacing: 0),
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      );

  static large(String text,
          {TextStyle? style,
          int? maxLines,
          Color? color,
          TextAlign? textAlign,
          String? fontFamily}) =>
      Text(
        text,
        style: style ??
            Ts.bodyLarge.copyWith(color: color, fontFamily: fontFamily,letterSpacing: 0),
        maxLines: maxLines,
        textAlign: textAlign,
      );

  static xLarge(String text,
          {TextStyle? style,
          int? maxLines,
          Color? color,
          TextAlign? textAlign,
          String? fontFamily}) =>
      Text(
        text,
        style: style ??
            Ts.bodyLarge.copyWith(color: color, fontFamily: fontFamily,letterSpacing: 0),
        maxLines: maxLines,
        textAlign: textAlign,
      );

  static headlineSmall(String text,
          {TextStyle? style,
          int? maxLines,
          Color? color,
          TextAlign? textAlign,
          FontWeight? fontWeight,
          String? fontFamily}) =>
      Text(
        text,
        style: style ??
            Ts.headlineSmall.copyWith(
                color: color, fontWeight: fontWeight, fontFamily: fontFamily,letterSpacing: 0),
        maxLines: maxLines,
        textAlign: textAlign,
      );

  static headlineMedium(String text,
          {TextStyle? style,
          int? maxLines,
          Color? color,
          TextAlign? textAlign,
          String? fontFamily}) =>
      Text(
        text,
        style: style ??
            Ts.headlineMedium.copyWith(color: color, fontFamily: fontFamily,letterSpacing: 0),
        maxLines: maxLines,
        textAlign: textAlign,
      );

  static headlineLarge(String text,
          {TextStyle? style,
          int? maxLines,
          Color? color,
          TextAlign? textAlign,
          String? fontFamily}) =>
      Text(
        text,
        style: style ??
            Ts.headlineLarge.copyWith(color: color, fontFamily: fontFamily,letterSpacing: 0),
        maxLines: maxLines,
        textAlign: textAlign,
      );
}
