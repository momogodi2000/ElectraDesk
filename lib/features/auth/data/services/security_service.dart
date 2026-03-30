import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import 'package:electradesk/core/database/app_database.dart';

class SecurityService {
  const SecurityService();

  String hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  String normalizeSecurityAnswer(String answer) {
    return answer.trim().toLowerCase();
  }

  String hashSecurityAnswer(String answer) {
    return hashPassword(normalizeSecurityAnswer(answer));
  }

  bool hasThreeDistinctQuestions(List<String> questions) {
    if (questions.length != 3) return false;
    final normalized = questions
        .map((q) => q.trim().toLowerCase())
        .where((q) => q.isNotEmpty)
        .toSet();
    return normalized.length == 3;
  }

  bool hasThreeNonEmptyAnswers(List<String> answers) {
    if (answers.length != 3) return false;
    return answers.every((a) => a.trim().isNotEmpty);
  }

  bool isTwoOfThreeVerified({
    required List<SecurityQuestion> storedQuestions,
    required List<String> answers,
  }) {
    if (storedQuestions.length < 3 || answers.length < 3) {
      return false;
    }

    var correctCount = 0;
    for (var i = 0; i < 3; i++) {
      final hashedInput = hashSecurityAnswer(answers[i]);
      if (storedQuestions[i].answer == hashedInput) {
        correctCount++;
      }
    }

    return correctCount >= 2;
  }

  Future<void> saveAdminSecurityQuestions({
    required AppDatabase db,
    required int userId,
    required List<String> questions,
    required List<String> answers,
  }) async {
    if (!hasThreeDistinctQuestions(questions)) {
      throw ArgumentError('Security questions must be 3 and distinct.');
    }
    if (!hasThreeNonEmptyAnswers(answers)) {
      throw ArgumentError('Security answers must be 3 and non-empty.');
    }

    await (db.delete(db.securityQuestions)..where((q) => q.userId.equals(userId))).go();
    for (var i = 0; i < 3; i++) {
      await db.into(db.securityQuestions).insert(
            SecurityQuestionsCompanion.insert(
              userId: userId,
              question: questions[i].trim(),
              answer: hashSecurityAnswer(answers[i]),
            ),
          );
    }
  }

  Future<bool> verifyAndResetPassword({
    required AppDatabase db,
    required String login,
    required List<String> answers,
    required String newPassword,
  }) async {
    final user = await (db.select(db.users)..where((u) => u.login.equals(login)))
        .getSingleOrNull();
    if (user == null) return false;

    final storedQuestions = await (db.select(db.securityQuestions)
          ..where((q) => q.userId.equals(user.id))
          ..orderBy([(q) => OrderingTerm.asc(q.id)]))
        .get();
    if (!isTwoOfThreeVerified(storedQuestions: storedQuestions, answers: answers)) {
      return false;
    }

    await (db.update(db.users)..where((u) => u.id.equals(user.id))).write(
          UsersCompanion(passwordHash: Value(hashPassword(newPassword))),
        );
    return true;
  }
}
