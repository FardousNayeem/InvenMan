import 'dart:typed_data';

import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/mailer.dart'
    show
        Address,
        MailerException,
        Message,
        SmtpClientAuthenticationException,
        SmtpMessageValidationException,
        SmtpNoGreetingException,
        SmtpUnsecureException,
        StreamAttachment;
import 'package:mailer/smtp_server.dart';

import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/models/shop_profile.dart';

class MailAttachment {
  final String fileName;
  final String contentType;
  final Uint8List bytes;

  const MailAttachment({
    required this.fileName,
    required this.contentType,
    required this.bytes,
  });
}

class OutgoingMail {
  final String fromName;
  final String fromAddress;
  final String to;
  final String? replyTo;
  final String subject;
  final String text;
  final List<MailAttachment> attachments;

  const OutgoingMail({
    required this.fromName,
    required this.fromAddress,
    required this.to,
    this.replyTo,
    required this.subject,
    required this.text,
    this.attachments = const [],
  });
}

/// A mail failure with a message safe to show and store. Server replies can
/// echo account details, so the raw exception text is never kept.
class MailSendException implements Exception {
  final String message;
  final bool isAuthProblem;

  const MailSendException(this.message, {this.isAuthProblem = false});

  @override
  String toString() => message;
}

/// How invoices leave the device. SMTP today; a hosted sender can implement
/// the same interface later without touching the outbox logic.
abstract class MailTransport {
  Future<void> send(OutgoingMail mail);
}

class SmtpMailTransport implements MailTransport {
  final ShopProfile profile;
  final String password;
  final Duration timeout;

  const SmtpMailTransport({
    required this.profile,
    required this.password,
    this.timeout = const Duration(seconds: 30),
  });

  SmtpServer get _server => SmtpServer(
    profile.smtpHost,
    port: profile.smtpPort,
    ssl: profile.smtpSecurity == SmtpSecurity.ssl,
    // Refuse servers that will not upgrade to TLS: the password and the
    // invoice must never cross the network in clear text.
    allowInsecure: false,
    ignoreBadCertificate: false,
    username: profile.smtpUsername,
    password: password,
  );

  @override
  Future<void> send(OutgoingMail mail) async {
    final message = Message()
      ..from = Address(mail.fromAddress, EmailAddress.headerSafe(mail.fromName))
      ..recipients.add(mail.to)
      ..subject = EmailAddress.headerSafe(mail.subject)
      ..text = mail.text
      ..attachments = [
        for (final a in mail.attachments)
          StreamAttachment(
            Stream.value(a.bytes),
            a.contentType,
            fileName: a.fileName,
          ),
      ];
    if (mail.replyTo != null && EmailAddress.isValid(mail.replyTo)) {
      message.headers['Reply-To'] = mail.replyTo!;
    }

    try {
      await mailer.send(message, _server, timeout: timeout);
    } on SmtpClientAuthenticationException {
      throw const MailSendException(
        'The mail server rejected the username or password. For Gmail, use an app password.',
        isAuthProblem: true,
      );
    } on SmtpUnsecureException {
      throw const MailSendException(
        'The mail server does not offer a secure connection, so nothing was sent.',
      );
    } on SmtpNoGreetingException {
      throw const MailSendException(
        'The mail server did not answer. Check the server name and port.',
      );
    } on SmtpMessageValidationException {
      throw const MailSendException('The email address was not accepted.');
    } on MailerException {
      throw const MailSendException('The mail server refused the message.');
    } on Exception {
      throw const MailSendException(
        'Could not reach the mail server. Check the internet connection.',
      );
    }
  }
}
