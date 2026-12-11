// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class UserModelAdapter extends TypeAdapter<UserModel> {
  @override
  final int typeId = 0;

  @override
  UserModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UserModel(
      id: fields[0] as int,
      name: fields[1] as String,
      phoneCode: fields[2] as String?,
      phone: fields[3] as String?,
      language: fields[4] as String,
      image: fields[5] as String?,
      accountRole: fields[6] as String,
      accountStatus: fields[7] as String,
      verifiedAt: fields[8] as dynamic,
      loginProvider: fields[9] as String,
      poet: fields[10] as PoetModel?,
      diamonds: fields[11] as int,
      postsLikeCount: fields[12] as int?,
      followersCount: fields[13] as int?,
      followingCount: fields[14] as int?,
      status: fields[15] as FollowStatus?,
      userThemes: (fields[16] as List?)?.cast<ThemeDetail>(),
      subscriptions: (fields[17] as List?)?.cast<UserSubscription>(),
      username: fields[18] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, UserModel obj) {
    writer
      ..writeByte(19)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.phoneCode)
      ..writeByte(3)
      ..write(obj.phone)
      ..writeByte(4)
      ..write(obj.language)
      ..writeByte(5)
      ..write(obj.image)
      ..writeByte(6)
      ..write(obj.accountRole)
      ..writeByte(7)
      ..write(obj.accountStatus)
      ..writeByte(8)
      ..write(obj.verifiedAt)
      ..writeByte(9)
      ..write(obj.loginProvider)
      ..writeByte(10)
      ..write(obj.poet)
      ..writeByte(11)
      ..write(obj.diamonds)
      ..writeByte(12)
      ..write(obj.postsLikeCount)
      ..writeByte(13)
      ..write(obj.followersCount)
      ..writeByte(14)
      ..write(obj.followingCount)
      ..writeByte(15)
      ..write(obj.status)
      ..writeByte(16)
      ..write(obj.userThemes)
      ..writeByte(17)
      ..write(obj.subscriptions)
      ..writeByte(18)
      ..write(obj.username);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class PoetModelAdapter extends TypeAdapter<PoetModel> {
  @override
  final int typeId = 1;

  @override
  PoetModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PoetModel(
      id: fields[0] as int,
      specializations: (fields[1] as List).cast<Specialization>(),
      literaryTitle: fields[2] as String?,
      biography: fields[3] as String?,
      address: fields[4] as String?,
      birthDate: fields[5] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, PoetModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.specializations)
      ..writeByte(2)
      ..write(obj.literaryTitle)
      ..writeByte(3)
      ..write(obj.biography)
      ..writeByte(4)
      ..write(obj.address)
      ..writeByte(5)
      ..write(obj.birthDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PoetModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SpecializationAdapter extends TypeAdapter<Specialization> {
  @override
  final int typeId = 2;

  @override
  Specialization read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Specialization(
      id: fields[0] as int,
      name: fields[1] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Specialization obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpecializationAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ThemeDetailAdapter extends TypeAdapter<ThemeDetail> {
  @override
  final int typeId = 4;

  @override
  ThemeDetail read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ThemeDetail(
      id: fields[1] as int,
      name: fields[2] as String,
      image: fields[3] as String,
      cost: fields[4] as double,
      refereersCount: fields[5] as int,
      gifts: (fields[6] as List).cast<Gift>(),
      flashs: (fields[7] as List).cast<Flash>(),
      backgrounds: (fields[8] as List?)?.cast<Background>(),
      isPaid: fields[9] as bool,
      activeBackground: fields[10] as Background?,
    );
  }

  @override
  void write(BinaryWriter writer, ThemeDetail obj) {
    writer
      ..writeByte(10)
      ..writeByte(1)
      ..write(obj.id)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.image)
      ..writeByte(4)
      ..write(obj.cost)
      ..writeByte(5)
      ..write(obj.refereersCount)
      ..writeByte(6)
      ..write(obj.gifts)
      ..writeByte(7)
      ..write(obj.flashs)
      ..writeByte(8)
      ..write(obj.backgrounds)
      ..writeByte(9)
      ..write(obj.isPaid)
      ..writeByte(10)
      ..write(obj.activeBackground);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThemeDetailAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class BackgroundAdapter extends TypeAdapter<Background> {
  @override
  final int typeId = 5;

  @override
  Background read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Background(
      id: fields[1] as int,
      background: fields[2] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Background obj) {
    writer
      ..writeByte(2)
      ..writeByte(1)
      ..write(obj.id)
      ..writeByte(2)
      ..write(obj.background);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BackgroundAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class FlashAdapter extends TypeAdapter<Flash> {
  @override
  final int typeId = 6;

  @override
  Flash read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Flash(
      id: fields[1] as int,
      name: fields[2] as String,
      filePath: fields[3] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Flash obj) {
    writer
      ..writeByte(3)
      ..writeByte(1)
      ..write(obj.id)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.filePath);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FlashAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class GiftAdapter extends TypeAdapter<Gift> {
  @override
  final int typeId = 7;

  @override
  Gift read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Gift(
      id: fields[1] as int,
      name: fields[2] as String,
      diamond: fields[3] as int,
      icon: fields[4] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Gift obj) {
    writer
      ..writeByte(4)
      ..writeByte(1)
      ..write(obj.id)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.diamond)
      ..writeByte(4)
      ..write(obj.icon);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GiftAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class UserSubscriptionAdapter extends TypeAdapter<UserSubscription> {
  @override
  final int typeId = 8;

  @override
  UserSubscription read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UserSubscription(
      id: fields[1] as int?,
      name: fields[2] as String?,
      isPaid: fields[3] as int?,
      cost: fields[4] as double?,
      durationType: fields[5] as String?,
      billingCycleDays: fields[6] as int?,
      available: fields[7] as int?,
      startDate: fields[8] as DateTime?,
      endDate: fields[9] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, UserSubscription obj) {
    writer
      ..writeByte(9)
      ..writeByte(1)
      ..write(obj.id)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.isPaid)
      ..writeByte(4)
      ..write(obj.cost)
      ..writeByte(5)
      ..write(obj.durationType)
      ..writeByte(6)
      ..write(obj.billingCycleDays)
      ..writeByte(7)
      ..write(obj.available)
      ..writeByte(8)
      ..write(obj.startDate)
      ..writeByte(9)
      ..write(obj.endDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserSubscriptionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class FollowStatusAdapter extends TypeAdapter<FollowStatus> {
  @override
  final int typeId = 3;

  @override
  FollowStatus read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return FollowStatus.pending;
      case 1:
        return FollowStatus.accepted;
      case 2:
        return FollowStatus.rejected;
      case 3:
        return FollowStatus.requested;
      default:
        return FollowStatus.pending;
    }
  }

  @override
  void write(BinaryWriter writer, FollowStatus obj) {
    switch (obj) {
      case FollowStatus.pending:
        writer.writeByte(0);
        break;
      case FollowStatus.accepted:
        writer.writeByte(1);
        break;
      case FollowStatus.rejected:
        writer.writeByte(2);
        break;
      case FollowStatus.requested:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FollowStatusAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
