import 'package:freezed_annotation/freezed_annotation.dart';

part 'distributor.freezed.dart';

/// Who the client gave a found item to, as the lookup answer says now
/// (app API guide §4.2; backend D67, DEC-432; final.md §19 N25): the
/// distributor of the moment of the check. Only what the result page
/// shows is kept: the name, and the WeChat or WhatsApp to reach them (the
/// user's decision of 2026-12-06). A part the answer leaves out or sends
/// malformed is `null`.
@freezed
abstract class Distributor with _$Distributor {
  const factory Distributor({
    required String name,

    /// `+` and 8 to 15 digits: it opens a chat.
    String? whatsApp,

    /// A WeChat ID or a phone number: WeChat has no link that opens a
    /// chat, so it is copied.
    String? weChat,
  }) = _Distributor;

  const Distributor._();

  /// The one way to reach them that is shown: WeChat when the answer has
  /// it, otherwise WhatsApp, never both; `null` with neither (the user's
  /// decision of 2026-12-06).
  DistributorContact? get contact => switch ((weChat, whatsApp)) {
    (final id?, _) => DistributorContact.weChat(id),
    (null, final number?) => DistributorContact.whatsApp(number),
    (null, null) => null,
  };
}

/// How to reach a distributor: by WeChat or by WhatsApp.
@freezed
sealed class DistributorContact with _$DistributorContact {
  /// A WeChat ID or number, which is copied.
  const factory DistributorContact.weChat(String value) = WeChatContact;

  /// A WhatsApp number, whose chat is opened.
  const factory DistributorContact.whatsApp(String value) = WhatsAppContact;
}
