import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cryptography/cryptography.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PeerKeyMissing implements Exception {
  @override
  String toString() =>
      'Il destinatario non ha ancora attivato la messaggistica sicura. Riprova più tardi.';
}

class CryptoService {
  CryptoService._();

  static final CryptoService instance = CryptoService._();

  static const _prefix = 'e1:';
  static const _storage = FlutterSecureStorage();

  final _x25519 = X25519();
  final _aes = AesGcm.with256bits();
  final _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  final _convKeys = <String, SecretKey>{};
  final _peerKeys = <String, SimplePublicKey>{};

  String? _pairUid;
  Future<SimpleKeyPair>? _pairFuture;

  static bool isEncrypted(String value) => value.startsWith(_prefix);

  static String peerOf(Map<String, dynamic> c, String uid) {
    final list = (c['participants'] as List?) ?? const [];
    for (final p in list) {
      if (p.toString() != uid) return p.toString();
    }
    return '';
  }

  Future<void> ensureKeys() async {
    try {
      await _keyPair();
    } catch (_) {}
  }

  Future<SimpleKeyPair> _keyPair() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Future.error(StateError('Utente non autenticato'));
    if (_pairUid != uid || _pairFuture == null) {
      _pairUid = uid;
      _convKeys.clear();
      _peerKeys.clear();
      _pairFuture = _loadPair(uid);
    }
    return _pairFuture!;
  }

  Future<SimpleKeyPair> _loadPair(String uid) async {
    try {
      final storeKey = 'r8ed_x25519_seed_$uid';
      var seedB64 = await _storage.read(key: storeKey);
      if (seedB64 == null) {
        final rnd = Random.secure();
        final seed = List<int>.generate(32, (_) => rnd.nextInt(256));
        seedB64 = base64Encode(seed);
        await _storage.write(key: storeKey, value: seedB64);
      }
      final pair = await _x25519.newKeyPairFromSeed(base64Decode(seedB64));
      final pub = await pair.extractPublicKey();
      final pubB64 = base64Encode(pub.bytes);
      final ref = FirebaseFirestore.instance.collection('public_keys').doc(uid);
      final snap = await ref.get();
      if (snap.data()?['x25519'] != pubB64) {
        await ref.set({
          'x25519': pubB64,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      return pair;
    } catch (_) {
      if (_pairUid == uid) _pairFuture = null;
      rethrow;
    }
  }

  Future<SimplePublicKey> _peerKey(String peerId) async {
    final cached = _peerKeys[peerId];
    if (cached != null) return cached;
    final snap = await FirebaseFirestore.instance
        .collection('public_keys')
        .doc(peerId)
        .get();
    final b64 = snap.data()?['x25519']?.toString() ?? '';
    if (b64.isEmpty) throw PeerKeyMissing();
    final key = SimplePublicKey(base64Decode(b64), type: KeyPairType.x25519);
    _peerKeys[peerId] = key;
    return key;
  }

  List<int> _pairInfo(String peerId) {
    final ids = [_pairUid ?? '', peerId]..sort();
    return utf8.encode(ids.join('|'));
  }

  Future<SecretKey> _convKey(String peerId) async {
    final pair = await _keyPair();
    final cached = _convKeys[peerId];
    if (cached != null) return cached;
    final pub = await _peerKey(peerId);
    final shared = await _x25519.sharedSecretKey(
      keyPair: pair,
      remotePublicKey: pub,
    );
    final key = await _hkdf.deriveKey(
      secretKey: shared,
      nonce: utf8.encode('r8ed-chat-v1'),
      info: _pairInfo(peerId),
    );
    _convKeys[peerId] = key;
    return key;
  }

  Future<String> encrypt(String text, String peerId) async {
    final key = await _convKey(peerId);
    final box = await _aes.encrypt(
      utf8.encode(text),
      secretKey: key,
      aad: _pairInfo(peerId),
    );
    return _prefix + base64Encode(box.concatenation());
  }

  Future<String> decrypt(String value, String peerId) async {
    if (!isEncrypted(value)) return value;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final key = await _convKey(peerId);
        final bytes = base64Decode(value.substring(_prefix.length));
        final box = SecretBox.fromConcatenation(
          bytes,
          nonceLength: 12,
          macLength: 16,
        );
        final clear = await _aes.decrypt(
          box,
          secretKey: key,
          aad: _pairInfo(peerId),
        );
        return utf8.decode(clear);
      } catch (_) {
        _convKeys.remove(peerId);
        _peerKeys.remove(peerId);
      }
    }
    return 'Messaggio non decifrabile';
  }
}

class DecryptedText extends StatefulWidget {
  final String value;
  final String peerId;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  const DecryptedText({
    super.key,
    required this.value,
    required this.peerId,
    this.style,
    this.maxLines,
    this.overflow,
  });

  @override
  State<DecryptedText> createState() => _DecryptedTextState();
}

class _DecryptedTextState extends State<DecryptedText> {
  late Future<String> _future = _load();

  Future<String> _load() =>
      CryptoService.instance.decrypt(widget.value, widget.peerId);

  @override
  void didUpdateWidget(covariant DecryptedText old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value || old.peerId != widget.peerId) {
      _future = _load();
    }
  }

  Widget _text(String s) =>
      Text(s, style: widget.style, maxLines: widget.maxLines, overflow: widget.overflow);

  @override
  Widget build(BuildContext context) {
    if (!CryptoService.isEncrypted(widget.value)) return _text(widget.value);
    return FutureBuilder<String>(
      future: _future,
      builder: (context, snap) => _text(snap.data ?? ''),
    );
  }
}
