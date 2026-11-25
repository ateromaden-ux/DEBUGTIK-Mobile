class StudentStats {
  final int modulesCompleted;
  final int averageScore;
  final int quizTaken;
  final int labFixed;

  StudentStats({
    required this.modulesCompleted,
    required this.averageScore,
    required this.quizTaken,
    required this.labFixed,
  });

  factory StudentStats.fromMateriList(List<dynamic> materi) {
    int completed = 0;
    int totalScore = 0;
    int quizCount = 0;
    int labCount = 0;

    for (var item in materi) {
      final progress = item['progress'];
      if (progress != null) {
        if (progress['status_kuis'] == 'selesai') {
          completed++;
          quizCount++;
          totalScore += (progress['nilai_kuis'] as num).toInt();
        }
        if (progress['status_lab'] == 'selesai') {
          labCount++;
        }
      }
    }

    return StudentStats(
      modulesCompleted: completed,
      averageScore: quizCount > 0 ? (totalScore ~/ quizCount) : 0,
      quizTaken: quizCount,
      labFixed: labCount,
    );
  }
}
