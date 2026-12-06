import 'package:freezed_annotation/freezed_annotation.dart';

part 'distributor.freezed.dart';

/// Who the client gave a found item to, as the lookup answer says now
/// (app API guide §4.2; backend D67, DEC-432; final.md §19 N25): the
/// distributor of the moment of the check, with their details as they are
/// today. Only [name] is sure; any other part the answer leaves out or
/// sends malformed is `null`, and its row is not shown.
@freezed
abstract class Distributor with _$Distributor {
  const factory Distributor({
    required String name,

    /// `+` and 8 to 15 digits, as sent; it can be called.
    String? phone,
    String? email,

    /// `+` and 8 to 15 digits: it opens a chat ([whatsAppLink]).
    String? whatsApp,

    /// A WeChat ID or a phone number: WeChat has no link that opens a
    /// chat, so it is copied.
    String? weChat,
    String? region,
    String? contactPerson,
  }) = _Distributor;

  const Distributor._();

  /// The chat with [whatsApp]: `https://wa.me/` and its digits without
  /// `+` (guide §4.2); `null` with no WhatsApp number.
  Uri? get whatsAppLink => switch (whatsApp) {
    final n? => Uri.https('wa.me', '/${n.substring(1)}'),
    null => null,
  };
}
