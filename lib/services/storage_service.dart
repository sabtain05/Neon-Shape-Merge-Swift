import 'dart:convert';
import 'dart:io';

class StorageService {
  final Map<String, String> _cache = {};
  File? _file;

  Future<void> init([Directory? baseDir]) async {
    try {
      final Directory dir = baseDir ?? Directory.systemTemp;
