import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emanga_app/AppScreen/app.dart';
import 'package:emanga_app/Creator/create_manga_screen.dart';
import 'package:emanga_app/Creator/creator_studio_screen.dart';
import 'package:emanga_app/Manga/manga_detail.dart';
import 'package:emanga_app/Model/payment_models.dart';
import 'package:emanga_app/Profile/login.dart';
import 'package:emanga_app/Screen/setting.dart';
import 'package:emanga_app/Widgets/creator_price_sheet.dart';
import 'package:emanga_app/Widgets/unlock_manga_sheet.dart';
import 'package:emanga_app/core/currency_format.dart';
import 'package:emanga_app/screens/admin_payments_screen.dart';
import 'package:emanga_app/screens/creator_revenue_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'readAll') return <String, String>{};
      return null;
    });
  });

  testWidgets('App renders Home, Category, My Shelf, Profile and Studio on Home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: App()));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('My Shelf'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Studio'), findsOneWidget);
    expect(find.text('Quick start'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
    await tester.pump();
    expect(find.text('Creator Studio'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
    await tester.pump();
    expect(find.text('For you'), findsOneWidget);
  });

  testWidgets('Tapping Category, My Shelf, and Profile tabs switches views', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: App()));
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.text('Category'));
    await tester.pump();
    expect(find.text('Category'), findsWidgets);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Action'), findsOneWidget);

    await tester.tap(find.text('My Shelf'));
    await tester.pump();
    expect(find.text('My Shelf'), findsWidgets);
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Downloads'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Keep your shelf in sync'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);

    await tester.drag(
      find.descendant(
        of: find.byType(RefreshIndicator),
        matching: find.byType(ListView),
      ).last,
      const Offset(0, -250),
    );
    await tester.pump();
    expect(find.text('Downloaded chapters'), findsOneWidget);
  });

  testWidgets('MangaDetailScreen displays offline download and bookmark actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MangaDetailScreen(
          mangaId: 1,
          title: 'Solo Leveling',
          genre: 'Action • Fantasy',
          heroTag: 'test-solo',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Solo Leveling'), findsOneWidget);
    expect(find.byIcon(Icons.download_rounded), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
  });

  testWidgets('LoginPage switches cleanly between Sign in and Create account', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pump();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Handle'), findsNothing);

    await tester.tap(find.text('Create account'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Handle'), findsOneWidget);
    expect(find.text('Send verification code'), findsOneWidget);
  });

  testWidgets('Setting screen renders Flip·Leaf preferences without errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Setting()));
    await tester.pump();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Chapter updates'), findsOneWidget);
    expect(find.text('Auto-hide reader bar'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Flip·Leaf v1.0.0'), 200);
    expect(find.text('Flip·Leaf v1.0.0'), findsOneWidget);
  });

  testWidgets('CreatorStudioScreen shows onboarding terms for standard users', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CreatorStudioScreen()));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Publish on FlipLeaf'), findsOneWidget);
    expect(find.text('Become a Creator'), findsOneWidget);
  });

  testWidgets('CreateMangaScreen renders cover picker and series form fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CreateMangaScreen()));
    await tester.pump();

    expect(find.text('New Series'), findsOneWidget);
    expect(find.text('Add Cover'), findsOneWidget);
    expect(find.text('ONGOING'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);
    expect(find.text('Create Series'), findsOneWidget);
  });

  test('MangaPaymentStatus enforces 3-tier access and formats paise in INR', () {
    const lockedStatus = MangaPaymentStatus(
      mangaId: 1,
      unlocked: false,
      pending: false,
      freeChapterLimit: 15,
      unlockPriceInr: 29,
      upiId: 'merchant@okicici',
      payeeName: 'FlipLeaf Store',
    );

    expect(lockedStatus.requiresLoginForChapter(1, isLoggedIn: false), isFalse);
    expect(lockedStatus.requiresLoginForChapter(3, isLoggedIn: false), isFalse);
    expect(lockedStatus.requiresLoginForChapter(4, isLoggedIn: false), isTrue);

    expect(lockedStatus.requiresPaymentForChapter(4, isLoggedIn: true), isFalse);
    expect(lockedStatus.requiresPaymentForChapter(15, isLoggedIn: true), isFalse);
    expect(lockedStatus.requiresPaymentForChapter(16, isLoggedIn: true), isTrue);

    final unlockedStatus = lockedStatus.copyWith(unlocked: true);
    expect(unlockedStatus.requiresPaymentForChapter(16, isLoggedIn: true), isFalse);

    expect(formatInrFromPaise(1500), '₹15');
    expect(formatInrFromPaise(1050), '₹10.50');
    expect(formatInrFromPaise(0), '₹0');
  });

  testWidgets('UnlockMangaSheet renders static QR, Copy UPI ID, and 1-tap pay CTA without UTR input', (
    WidgetTester tester,
  ) async {
    const status = MangaPaymentStatus(
      mangaId: 1,
      unlocked: false,
      pending: false,
      lastRejectionReason: 'Payment not found in statement',
      freeChapterLimit: 10,
      unlockPriceInr: 29,
      upiId: 'flipleaf@upi',
      payeeName: 'FlipLeaf',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                showUnlockMangaSheet(
                  context,
                  mangaId: 1,
                  mangaTitle: 'Solo Leveling',
                  initialStatus: status,
                );
              },
              child: const Text('Open Paywall'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Paywall'));
    await tester.pumpAndSettle();

    expect(find.text('SERIES PASS'), findsOneWidget);
    expect(find.text('Solo Leveling'), findsOneWidget);
    expect(
      find.text('Unlock Chapter 11 and all upcoming chapters forever.'),
      findsOneWidget,
    );
    expect(
      find.text('Previous request rejected: Payment not found in statement'),
      findsOneWidget,
    );
    expect(find.text('flipleaf@upi'), findsOneWidget);
    expect(find.text('Copy UPI ID'), findsOneWidget);
    expect(find.text('I Have Paid ₹29'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('UnlockMangaSheet shows Verification Pending state when pending is true', (
    WidgetTester tester,
  ) async {
    const pendingStatus = MangaPaymentStatus(
      mangaId: 1,
      unlocked: false,
      pending: true,
      freeChapterLimit: 15,
      unlockPriceInr: 15,
      upiId: 'flipleaf@upi',
      payeeName: 'FlipLeaf',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                showUnlockMangaSheet(
                  context,
                  mangaId: 1,
                  mangaTitle: 'Solo Leveling',
                  initialStatus: pendingStatus,
                );
              },
              child: const Text('Open Pending'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Pending'));
    await tester.pumpAndSettle();

    expect(find.text('Verification Pending'), findsOneWidget);
    expect(
      find.text(
        'Your payment is being verified by the admin. Usually approved within a few minutes.',
      ),
      findsOneWidget,
    );
    expect(find.text('Refresh Status'), findsOneWidget);
    expect(find.text('Copy UPI ID'), findsNothing);
  });

  testWidgets('AdminPaymentsScreen renders 5-tab Admin Console', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AdminPaymentsScreen()));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Admin Console'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Approvals'), findsOneWidget);
    expect(find.text('Creators & Pricing'), findsOneWidget);
    expect(find.text('Payouts'), findsOneWidget);
    expect(find.text('Config'), findsOneWidget);
  });

  testWidgets('CreatorRevenueScreen mounts cleanly and CreatorPriceSheet toggles default vs custom pricing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CreatorRevenueScreen()));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Creator Revenue'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                showCreatorPriceSheet(
                  context,
                  mangaId: 7,
                  mangaTitle: 'Chainsaw Man',
                  initialUseDefault: true,
                  defaultPriceInr: 15,
                  defaultFreeChapterLimit: 15,
                );
              },
              child: const Text('Set Price'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Set Price'));
    await tester.pumpAndSettle();

    expect(find.text('SERIES PRICING'), findsOneWidget);
    expect(find.text('Chainsaw Man'), findsOneWidget);
    expect(find.text('Use Platform Default'), findsOneWidget);
    expect(find.text('Set Custom Price'), findsOneWidget);
    expect(find.text('Platform Default: ₹15'), findsOneWidget);

    await tester.tap(find.text('Set Custom Price'));
    await tester.pump();
    expect(find.text('Custom Unlock Price (₹)'), findsOneWidget);
    expect(find.text('Free Chapters'), findsOneWidget);
    expect(find.text('Save Pricing'), findsOneWidget);
  });
}
