import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UploadService {
  static Future<void> pickAndUploadBook(BuildContext context) async {
    try {
      // Sadece TXT dosyalarını seçtiriyoruz (En temiz yöntem)
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt'],
      );

      if (result == null) return; // Vazgeçildi

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yükleniyor... Lütfen bekleyin ⏳')),
      );

      PlatformFile file = result.files.first;
      String fileName = file.name;

      // 1. Firebase Storage'a Yükle
      final storageRef = FirebaseStorage.instance.ref().child('books/$fileName');
      UploadTask uploadTask;

      if (file.path != null) {
        uploadTask = storageRef.putFile(File(file.path!));
      } else {
        uploadTask = storageRef.putData(file.bytes!);
      }

      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      // 2. Firestore'a Kaydet
      String title = fileName.replaceAll('.txt', '').replaceAll('_', ' ').toUpperCase();

      await FirebaseFirestore.instance.collection('reading_materials').add({
        'title': title,
        'type': 'book',
        'level': 'B1',
        'category': 'Uploaded',
        'contentUrl': downloadUrl, // Linki kaydettik
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Başarılı! Kitap eklendi. ✅'),
          backgroundColor: Colors.green,
        ),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: $e')),
      );
    }
  }
}