import 'package:json_annotation/json_annotation.dart';

part 'verification_dtos.g.dart';

/// `GET formats` → `data` (app API guide §4.1).
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class FormatsDto {
  const FormatsDto({
    required this.serial,
    required this.qr,
  });

  factory FormatsDto.fromJson(Map<String, dynamic> json) =>
      _$FormatsDtoFromJson(json);

  final SerialFormatDto serial;
  final CodeFormatDto qr;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class CodeFormatDto {
  const CodeFormatDto({required this.length, required this.characters});

  factory CodeFormatDto.fromJson(Map<String, dynamic> json) =>
      _$CodeFormatDtoFromJson(json);

  final int length;
  final String characters;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class SerialFormatDto {
  const SerialFormatDto({required this.maxDigits});

  factory SerialFormatDto.fromJson(Map<String, dynamic> json) =>
      _$SerialFormatDtoFromJson(json);

  final int maxDigits;
}

/// `POST lookups` → `data` (app API guide §4.2; backend DEC-431). Every
/// answer has `ref`, `result`, `at` and `city` (`at` and `city` missing
/// until the change reaches the test server: notice of 2026-11-25);
/// `item` is missing for `not_found` and `unassigned`; `reasons` only with
/// `warning`. Of the consumers' checks (`consumer`) only `checked` is read
/// (the user's decision of 2026-11-30, final.md §19 N14).
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class LookupResultDto {
  const LookupResultDto({
    required this.ref,
    required this.result,
    this.at,
    this.reasons = const [],
    this.city,
    this.item,
    this.consumerChecked,
    this.distributor,
  });

  factory LookupResultDto.fromJson(Map<String, dynamic> json) =>
      _$LookupResultDtoFromJson(json);

  final String ref;
  final String result;
  @JsonKey(defaultValue: <String>[])
  final List<String> reasons;

  /// The check's time, in UTC; `null` in an answer of the test server
  /// before the change reaches it. A time of the wrong form is refused.
  final String? at;

  /// `null` when not known.
  final String? city;
  final ItemDto? item;

  /// `consumer.checked`: whether consumers checked this code on the
  /// website. `null` when `consumer` is missing or not of the documented
  /// shape: no card, never a refusal.
  @JsonKey(readValue: _consumerChecked)
  final bool? consumerChecked;

  /// `distributor` (guide §4.2; backend D67, DEC-432): who the client gave
  /// the item to. `null` when it is `null`, missing (an older server) or
  /// not an object with a name: no card, never a refusal.
  @JsonKey(fromJson: DistributorDto.read)
  final DistributorDto? distributor;
}

/// `distributor` of a lookup answer (guide §4.2), read leniently by hand:
/// the answer is the item's, and a malformed distributor must never refuse
/// it (final.md §19 N25). A part that is missing, blank or not text is
/// `null`; a phone or WhatsApp number not of the documented form (`+` and
/// 8 to 15 digits) too, so that nothing calls or opens a wrong number.
class DistributorDto {
  const DistributorDto({
    required this.name,
    this.phone,
    this.email,
    this.whatsapp,
    this.wechat,
    this.region,
    this.contactPerson,
  });

  final String name;
  final String? phone;
  final String? email;
  final String? whatsapp;
  final String? wechat;
  final String? region;
  final String? contactPerson;

  /// A phone or WhatsApp number: `+` and 8 to 15 digits.
  static final _number = RegExp(r'^\+\d{8,15}$');

  /// The distributor in [json], or `null` when there is none of the
  /// documented shape.
  static DistributorDto? read(Object? json) {
    if (json is! Map) return null;
    String? text(String key) => switch (json[key]) {
      final String s when s.trim().isNotEmpty => s.trim(),
      _ => null,
    };
    String? number(String key) => switch (text(key)) {
      final n? when _number.hasMatch(n) => n,
      _ => null,
    };
    final name = text('name');
    if (name == null) return null;
    return DistributorDto(
      name: name,
      phone: number('phone'),
      email: text('email'),
      whatsapp: number('whatsapp'),
      wechat: text('wechat'),
      region: text('region'),
      contactPerson: text('contact_person'),
    );
  }
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class ItemDto {
  const ItemDto({
    required this.serial,
    required this.code,
    required this.product,
    required this.batch,
  });

  factory ItemDto.fromJson(Map<String, dynamic> json) =>
      _$ItemDtoFromJson(json);

  final String serial;
  final String code;
  final ProductDto product;
  final BatchDto batch;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class ProductDto {
  const ProductDto({
    required this.name,
    this.genericName,
    this.shortName,
    this.pictureUrl,
  });

  factory ProductDto.fromJson(Map<String, dynamic> json) =>
      _$ProductDtoFromJson(json);

  final String name;
  final String? genericName;
  final String? shortName;
  final String? pictureUrl;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class BatchDto {
  const BatchDto({required this.number, this.made, this.expires});

  factory BatchDto.fromJson(Map<String, dynamic> json) =>
      _$BatchDtoFromJson(json);

  final String number;
  final String? made;
  final String? expires;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class SessionTotalsDto {
  const SessionTotalsDto({
    required this.id,
    required this.scanned,
    required this.valid,
    required this.warning,
    required this.notFound,
    required this.unassigned,
    this.left,
  });
  factory SessionTotalsDto.fromJson(Map<String, dynamic> json) =>
      _$SessionTotalsDtoFromJson(json);
  final String id;
  final int scanned;
  final int valid;
  final int warning;
  final int notFound;
  final int unassigned;
  final int? left;
}

/// One read of scanner mode (app API guide §4.3): the lookup and, beside
/// it in the same object, the session's totals and `repeat`.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class ScanResultDto {
  const ScanResultDto({
    required this.session,
    required this.repeat,
    required this.result,
  });
  factory ScanResultDto.fromJson(Map<String, dynamic> json) =>
      _$ScanResultDtoFromJson(json);
  final SessionTotalsDto session;
  final bool repeat;

  /// The lookup, read from the whole object (production audit P-31).
  @JsonKey(readValue: _whole)
  final LookupResultDto result;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class SessionSummaryDto {
  const SessionSummaryDto({
    required this.id,
    required this.kind,
    required this.status,
    required this.startedAt,
    required this.lastScanAt,
    required this.scanned,
    required this.valid,
    required this.warning,
    required this.notFound,
    required this.unassigned,
  });
  factory SessionSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$SessionSummaryDtoFromJson(json);
  final String id;
  final String kind;
  final String status;
  final String startedAt;
  final String lastScanAt;
  final int scanned;
  final int valid;
  final int warning;
  final int notFound;
  final int unassigned;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class SessionsPageDto {
  const SessionsPageDto({required this.sessions, this.nextCursor});
  factory SessionsPageDto.fromJson(Map<String, dynamic> json) =>
      _$SessionsPageDtoFromJson(json);
  final List<SessionSummaryDto> sessions;
  final String? nextCursor;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class SerialStackDto {
  const SerialStackDto({required this.session, required this.items});
  factory SerialStackDto.fromJson(Map<String, dynamic> json) =>
      _$SerialStackDtoFromJson(json);
  final SessionTotalsDto session;
  final List<SerialStackItemDto> items;
}

/// One row of a serial stack (app API guide §4.7): the serial as sent
/// and, in the same object, its lookup.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class SerialStackItemDto {
  const SerialStackItemDto({required this.serial, required this.result});
  factory SerialStackItemDto.fromJson(Map<String, dynamic> json) =>
      _$SerialStackItemDtoFromJson(json);
  final String serial;

  /// The lookup, read from the whole row (production audit P-31).
  @JsonKey(readValue: _whole)
  final LookupResultDto result;
}

/// A field read from the whole object it sits in, not from one key.
Object? _whole(Map<dynamic, dynamic> json, String _) => json;

/// `consumer.checked` when it is a true/false, otherwise `null`.
Object? _consumerChecked(Map<dynamic, dynamic> json, String _) =>
    switch (json['consumer']) {
      {'checked': final bool checked} => checked,
      _ => null,
    };
