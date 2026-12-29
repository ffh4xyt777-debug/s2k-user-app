import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguage {
  static String current = 'en'; // 'en' or 'bn'

  // সব লেখার অনুবাদ
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'welcome_back': 'Welcome Back',
      'sign_in_journey': 'Sign in to continue your journey',
      'video_btn': 'account khulte na parle ei khane click kore video dekhun',
      'email_or_username': 'Email or Username',
      'password': 'Password',
      'remember_me': 'Remember Me',
      'forgot_password': 'Forgot\nUsername or\nPassword?',
      'login': 'Login',
      'no_account': "Don't have an account? ",
      'sign_up': 'Sign Up',
      'create_account': 'Create an account',
      'start_journey': 'Start your journey with us',
      'username': 'Username',
      'enter_username': 'Enter your username',
      'email': 'Email',
      'tap_gmail': 'Tap to select Gmail account',
      'phone': 'Phone Number',
      'enter_phone': 'Enter 11-digit number',
      'enter_password': 'Enter your password',
      'confirm_password': 'Confirm Password',
      'confirm_password_hint': 'Confirm your password',
      'agree_rules': 'I agree to all Rules, Regulations and Policy',
      'register': 'Register',
      'already_account': 'Already have an account? ',
      'sign_in': 'Sign In',
      'lang_label': 'English',
    },
    'bn': {
      'welcome_back': 'স্বাগতম',
      'sign_in_journey': 'আপনার যাত্রা চালিয়ে যেতে লগইন করুন',
      'video_btn': 'অ্যাকাউন্ট খুলতে না পারলে এখানে ক্লিক করে ভিডিও দেখুন',
      'email_or_username': 'ইমেইল বা ইউজারনেম',
      'password': 'পাসওয়ার্ড',
      'remember_me': 'মনে রাখুন',
      'forgot_password': 'ইউজারনেম বা\nপাসওয়ার্ড ভুলে\nগেছেন?',
      'login': 'লগইন',
      'no_account': 'অ্যাকাউন্ট নেই? ',
      'sign_up': 'সাইন আপ',
      'create_account': 'অ্যাকাউন্ট তৈরি করুন',
      'start_journey': 'আমাদের সাথে আপনার যাত্রা শুরু করুন',
      'username': 'ইউজারনেম',
      'enter_username': 'আপনার ইউজারনেম লিখুন',
      'email': 'ইমেইল',
      'tap_gmail': 'জিমেইল অ্যাকাউন্ট নির্বাচন করতে ট্যাপ করুন',
      'phone': 'ফোন নম্বর',
      'enter_phone': '১১ ডিজিটের নম্বর লিখুন',
      'enter_password': 'আপনার পাসওয়ার্ড লিখুন',
      'confirm_password': 'পাসওয়ার্ড নিশ্চিত করুন',
      'confirm_password_hint': 'আপনার পাসওয়ার্ড নিশ্চিত করুন',
      'agree_rules': 'আমি সব নিয়ম, বিধি ও নীতিতে সম্মত',
      'register': 'রেজিস্টার',
      'already_account': 'ইতিমধ্যে অ্যাকাউন্ট আছে? ',
      'sign_in': 'সাইন ইন',
      'lang_label': 'বাংলা',
    },
  };

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    current = prefs.getString('app_lang') ?? 'en';
  }

  static Future<void> setLanguage(String lang) async {
    current = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_lang', lang);
  }

  static String t(String key) {
    return _translations[current]?[key] ?? _translations['en']?[key] ?? key;
  }
}
