// lib/services/persistence_service.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled/models/chat_message.dart';

class PersistenceService {
  // --- NEW METHOD ---
  // This is the missing method that ChatService needs.
  // It reads the saved DB credentials and returns them as a map.
  Future<Map<String, dynamic>?> getDbConfig() async {
    final prefs = await SharedPreferences.getInstance();

    final host = prefs.getString('db_host');
    final port = prefs.getInt('db_port');
    final dbname = prefs.getString('db_name');
    final user = prefs.getString('db_user');
    final pass = prefs.getString('db_pass');

    // If any of the essential details are missing, we can't build a config.
    if (host == null || port == null || dbname == null || user == null || pass == null) {
      return null;
    }

    return {
      'host': host,
      'port': port,
      'dbname': dbname,
      'user': user,
      'password': pass,
    };
  }
  // --- END OF NEW METHOD ---


  // --- Your existing methods (assuming their structure based on your HomePage) ---
  Future<bool> isDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_dark_mode') ?? true;
  }

  Future<void> saveTheme(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode', isDark);
  }

  // Alias for saveTheme to maintain compatibility
  Future<void> setDarkMode(bool isDark) async {
    await saveTheme(isDark);
  }

  Future<List<String>> getConversationKeys() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('conversation_keys') ?? [];
  }

  Future<void> saveConversationKeys(List<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('conversation_keys', keys);
  }

  // Add missing method for saving a single conversation key
  Future<void> saveConversationKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = await getConversationKeys();
    if (!keys.contains(key)) {
      keys.add(key);
      await saveConversationKeys(keys);
    }
  }

  Future<void> saveMessages(String conversationId, List<ChatMessage> messages) async {
    final prefs = await SharedPreferences.getInstance();
    final messagesJson = messages.map((m) => m.toJson()).toList();
    await prefs.setString(conversationId, json.encode(messagesJson));
  }

  // Add missing method for getting messages (alias for loadConversation)
  Future<List<ChatMessage>> getMessages(String conversationId) async {
    return await loadConversation(conversationId);
  }

  Future<List<ChatMessage>> loadConversation(String conversationId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(conversationId);
    if (jsonString == null) return [];
    final List<dynamic> jsonList = json.decode(jsonString);
    return jsonList.map((json) => ChatMessage.fromJson(json)).toList();
  }

  // Add missing method for deleting a conversation
  Future<void> deleteConversation(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = await getConversationKeys();
    keys.remove(key);
    await saveConversationKeys(keys);
    await prefs.remove(key); // Remove the conversation data
  }

  Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}