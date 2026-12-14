import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';
import 'location_autocomplete_field.dart';

Future<void> showInviteShareSheet(BuildContext context) async {
  final state = context.read<AppState>();
  final message = state.inviteShareMessage;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      return Container(
        margin: const EdgeInsets.all(12),
        padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadii.xxl),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Invite friends',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                    height: 1.4,
                  ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: message));
                  Navigator.pop(ctx);
                  showAppSnack(
                    context,
                    'Invite message copied — paste in WhatsApp',
                  );
                },
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: const Text('WhatsApp · Copy invite'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: 'https://ridesaathi.app/invite/${state.referralCode}'),
                  );
                  Navigator.pop(ctx);
                  showAppSnack(context, 'Invite link copied');
                },
                icon: const Icon(Icons.link_rounded, size: 18),
                label: const Text('Copy Invite Link'),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> showPaymentMethodsSheet(BuildContext context) async {
  final upiCtrl = TextEditingController();
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Consumer<AppState>(
        builder: (ctx, state, _) {
          final bottom = MediaQuery.viewInsetsOf(ctx).bottom +
              MediaQuery.paddingOf(ctx).bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadii.xxl),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payment methods',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 8),
                  if (state.paymentMethods.isEmpty)
                    Text(
                      'No UPI IDs saved yet.',
                      style: TextStyle(color: AppColors.muted),
                    )
                  else
                    ...state.paymentMethods.map(
                      (m) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.account_balance_wallet_outlined),
                        title: Text(m.label),
                        subtitle: Text(m.isDefault ? 'Default UPI' : 'UPI'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () => state.removePaymentMethod(m.id),
                        ),
                      ),
                    ),
                  TextField(
                    controller: upiCtrl,
                    decoration: const InputDecoration(
                      labelText: 'UPI ID',
                      hintText: 'rahul@upi',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        state.addPaymentMethod(upiCtrl.text);
                        upiCtrl.clear();
                        showAppSnack(context, 'UPI saved');
                      },
                      child: const Text('Add UPI ID'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  upiCtrl.dispose();
}

Future<void> showRideReceiptsSheet(BuildContext context) async {
  final state = context.read<AppState>();
  final fmt = DateFormat('d MMM yyyy · h:mm a');
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      final passes = state.passes;
      return Container(
        margin: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.75,
        ),
        padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadii.xxl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ride receipts',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: passes.isEmpty
                  ? Center(
                      child: Text(
                        'No bookings yet. Receipts appear after you travel.',
                        style: TextStyle(color: AppColors.muted),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      itemCount: passes.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final p = passes[i];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${p.ride.fromCity} → ${p.ride.toCity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                fmt.format(p.ride.departureTime),
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text('Fare · ₹${p.totalInr}'),
                              Text('Seats · ${p.seatsBooked}'),
                              Text('GST (5%) · ₹${(p.totalInr * 0.05).round()}'),
                              Text(
                                'Status · ${p.status.name}',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> showFuelVoucherSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Consumer<AppState>(
        builder: (ctx, state, _) {
          final bottom = MediaQuery.paddingOf(ctx).bottom;
          return Container(
            margin: const EdgeInsets.all(12),
            padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadii.xxl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Redeem Fuel Vouchers',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${state.walletPoints} points · 500 pts = ₹250 voucher',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: state.walletPoints < 500
                            ? null
                            : () {
                                final ok = state.redeemFuelVoucher(brand: 'IOCL');
                                if (ok) {
                                  showAppSnack(
                                    context,
                                    'IOCL voucher generated',
                                  );
                                }
                              },
                        child: const Text('IOCL · 500 pts'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: state.walletPoints < 500
                            ? null
                            : () {
                                final ok = state.redeemFuelVoucher(brand: 'HPCL');
                                if (ok) {
                                  showAppSnack(
                                    context,
                                    'HPCL voucher generated',
                                  );
                                }
                              },
                        child: const Text('HPCL · 500 pts'),
                      ),
                    ),
                  ],
                ),
                if (state.fuelVouchers.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Your vouchers',
                    style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  ...state.fuelVouchers.take(5).map(
                        (v) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${v.brand} · ₹${v.valueInr}'),
                          subtitle: Text(v.code),
                          trailing: IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: v.code));
                              showAppSnack(context, 'Voucher code copied');
                            },
                          ),
                        ),
                      ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showSavedRoutesSheet(BuildContext context) async {
  final state = context.read<AppState>();
  final homeCtrl = TextEditingController(text: state.homeLabel);
  final homeCityCtrl = TextEditingController(text: state.homeCity);
  final officeCtrl = TextEditingController(text: state.officeLabel);
  final officeCityCtrl = TextEditingController(text: state.officeCity);
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final bottom = MediaQuery.viewInsetsOf(ctx).bottom +
          MediaQuery.paddingOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xxl),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saved Routes (Home ↔ Office)',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: homeCtrl,
                  decoration: const InputDecoration(labelText: 'Home label'),
                ),
                const SizedBox(height: 8),
                LocationAutocompleteField(
                  controller: homeCityCtrl,
                  hintText: 'Home city',
                  filledStyle: true,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: officeCtrl,
                  decoration: const InputDecoration(labelText: 'Office label'),
                ),
                const SizedBox(height: 8),
                LocationAutocompleteField(
                  controller: officeCityCtrl,
                  hintText: 'Office city',
                  filledStyle: true,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      state.setSavedRoutes(
                        homeLabel: homeCtrl.text,
                        homeCity: homeCityCtrl.text,
                        officeLabel: officeCtrl.text,
                        officeCity: officeCityCtrl.text,
                      );
                      Navigator.pop(ctx);
                      showAppSnack(context, 'Saved routes updated');
                    },
                    child: const Text('Save routes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  homeCtrl.dispose();
  homeCityCtrl.dispose();
  officeCtrl.dispose();
  officeCityCtrl.dispose();
}

Future<void> showLanguageSheet(BuildContext context) async {
  const options = [
    'English (India)',
    'हिन्दी (Hindi)',
    'বাংলা (Bengali)',
  ];
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final state = context.read<AppState>();
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      return Container(
        margin: const EdgeInsets.all(12),
        padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadii.xxl),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Language',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            ...options.map(
              (lang) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(lang),
                trailing: state.appLanguage == lang
                    ? const Icon(Icons.check_rounded, color: AppColors.success)
                    : null,
                onTap: () {
                  state.setAppLanguage(lang);
                  Navigator.pop(ctx);
                  showAppSnack(context, 'Language · $lang');
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> showNotificationsSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Consumer<AppState>(
        builder: (ctx, state, _) {
          final bottom = MediaQuery.paddingOf(ctx).bottom;
          return Container(
            margin: const EdgeInsets.all(12),
            padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadii.xxl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifications',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Push alerts'),
                  value: state.notifyPush,
                  onChanged: (v) => state.setNotificationPrefs(push: v),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Email alerts'),
                  value: state.notifyEmail,
                  onChanged: (v) => state.setNotificationPrefs(email: v),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('SMS alerts'),
                  value: state.notifySms,
                  onChanged: (v) => state.setNotificationPrefs(sms: v),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showSupportSheet(BuildContext context) async {
  final issueCtrl = TextEditingController();
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final bottom = MediaQuery.viewInsetsOf(ctx).bottom +
          MediaQuery.paddingOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xxl),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '24×7 Help & Safety',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: issueCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Describe your issue',
                  hintText: 'Booking help, refund, safety concern…',
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showAppSnack(context, 'Support ticket submitted');
                    context.read<AppState>().setShellIndex(3);
                  },
                  child: const Text('Submit ticket'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showAppSnack(
                      context,
                      'SOS alert sent to your trusted contacts',
                    );
                  },
                  icon: const Icon(Icons.sos_rounded),
                  label: const Text('Trigger SOS alert'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  issueCtrl.dispose();
}
