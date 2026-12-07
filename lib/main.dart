import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'data/repositories/progress_repository.dart';
import 'data/services/auth_service.dart';
import 'data/services/firestore_progress_store.dart';
import 'data/services/sql_practice_service.dart';
import 'firebase_options.dart';
import 'presentation/cubits/auth/auth_cubit.dart';
import 'presentation/cubits/progress/progress_cubit.dart';
import 'presentation/cubits/quiz/quiz_cubit.dart';
import 'presentation/cubits/sql/sql_practice_cubit.dart';
import 'presentation/cubits/word/word_cubit.dart';
import 'router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(DevocaApp(auth: AuthService()));
}

class DevocaApp extends StatelessWidget {
  /// 없으면(테스트 등) 로그인 없이 로컬 저장만 한다.
  final AuthService? auth;

  const DevocaApp({super.key, this.auth});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        RepositoryProvider(create: (_) => SqlPracticeService()),
        // 진도 저장소는 하나만 두고 모든 Cubit이 같이 쓴다 (클라우드 연결 상태 공유)
        RepositoryProvider(create: (_) => ProgressRepository()),
        BlocProvider(create: (_) => WordCubit()),
        BlocProvider(create: (_) => QuizCubit()),
        BlocProvider(
          create: (context) => ProgressCubit(context.read<ProgressRepository>()),
        ),
        BlocProvider(
          create: (context) => SqlPracticeCubit(
            context.read<SqlPracticeService>(),
            context.read<ProgressRepository>(),
          ),
        ),
        BlocProvider(
          lazy: false,
          create: (context) => AuthCubit(
            auth: auth,
            repo: context.read<ProgressRepository>(),
            storeFor: (uid) => FirestoreProgressStore(uid),
          ),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          // 로그인해서 클라우드 기록을 합쳤으면 화면의 진도를 다시 읽는다
          BlocListener<AuthCubit, AuthState>(
            listenWhen: (a, b) => a.syncVersion != b.syncVersion,
            listener: (context, _) {
              context.read<ProgressCubit>().reload();
              context.read<SqlPracticeCubit>().reload();
            },
          ),
          // SQL 문제를 풀어도 오늘을 학습한 날로 친다
          BlocListener<SqlPracticeCubit, SqlPracticeState>(
            listenWhen: (a, b) =>
                a.status != SqlPracticeStatus.correct &&
                b.status == SqlPracticeStatus.correct,
            listener: (context, _) =>
                context.read<ProgressCubit>().markStudiedToday(),
          ),
        ],
        child: MaterialApp.router(
          title: 'Devoca',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF4355B9),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            cardTheme: const CardThemeData(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
            navigationBarTheme: const NavigationBarThemeData(
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            ),
          ),
          routerConfig: appRouter,
        ),
      ),
    );
  }
}
