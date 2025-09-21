import 'package:flutter/material.dart';
import 'package:kgm_real_estate/screens/al_shahama_screen.dart';
import 'package:kgm_real_estate/screens/electra_building_screen.dart';
import 'package:kgm_real_estate/screens/hamdan_offices_screen.dart';
import 'package:kgm_real_estate/screens/tahnoon_building_screen.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/pdc_cheques_screen.dart';
import 'package:kgm_real_estate/screens/receipt_cheques/receipt_cheques_screen.dart';
import '../screens/renewals_screen.dart';
import 'package:kgm_real_estate/screens/bank_loan/bank_loan_screen.dart';
import '../screens/hamdan_sultan_screen.dart';
import '../screens/big_mart_screen.dart';
import '../screens/tourist_club_screen.dart';
import '../screens/sharjah_bank_screen.dart';
import '../screens/mbz_building_screen.dart';
import '../screens/al_raha_screen.dart';
import '../screens/villa_albateen_screen.dart';
import '../screens/salam_flats_screen.dart';
import '../screens/petty_cash_screen.dart';
import '../screens/addc_screen.dart';
import '../screens/al_menhaly_building_screen.dart';


class Tenant {
  final String name;
  final String imagePath;
  Tenant({required this.name, required this.imagePath});
}

final List<Tenant> tenants = [
  Tenant(name: 'Jamal',      imagePath: 'lib/assets/user_jamal.png'),
  Tenant(name: 'Sherif',   imagePath: 'lib/assets/user_sherif.png'),
  Tenant(name: 'Waleed',   imagePath: 'lib/assets/user_waleed.png'),
  Tenant(name: 'Abu Khaled',   imagePath: 'lib/assets/user_abuKhaled.png'),
  Tenant(name: 'Abdo',   imagePath: 'lib/assets/user_abdo.png'),
  Tenant(name: 'Watheq',   imagePath: 'lib/assets/user_watheq.png'),
  Tenant(name: 'Shoeb',   imagePath: 'lib/assets/user_shoeb.png'),
  Tenant(name: 'Nour',   imagePath: 'lib/assets/user_nour.png'),
];

class SideMenuDrawer extends StatelessWidget {
  final String username;
  const SideMenuDrawer({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    final Tenant currentUser = tenants.firstWhere(
          (t) => t.name.toLowerCase() == username.toLowerCase(),
      orElse: () => Tenant(name: 'Unknown', imagePath: 'lib/assets/default_user.png'),
    );

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFF333B4F),
            padding: const EdgeInsets.only(top: 40, bottom: 16),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundImage: AssetImage(currentUser.imagePath),
                ),
                const SizedBox(height: 12),
                Text(
                  'Mr. ${currentUser.name}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'KGM Real Estate',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          _buildTile(context, Icons.receipt_long, 'PDC Cheques', const PdcChequesScreen()),
          _buildTile(context, Icons.payment, 'Receipt Cheques', const ReceiptChequesScreen()),
          _buildTile(context, Icons.update, 'Renewals', const RenewalsScreen()),
          _buildTile(context, Icons.account_balance, 'Bank Loan', const BankLoanScreen()),
          _buildTile(context, Icons.money, 'Petty Cash', const PettyCashScreen()),
          _buildTile(context, Icons.money, 'Investors ADDC', const AddcScreen()),
          const Divider(),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: true, // ✅ مفتوحة تلقائيًا
              leading: const Icon(Icons.apartment, size: 22),
              title: const Text(
                'Projects',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              childrenPadding: const EdgeInsets.only(left: 8),
              tilePadding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildTile(context, Icons.arrow_right, 'Al Menhaly Building', const AlMenhalyBuildingScreen()),
                _buildTile(context, Icons.arrow_right, 'Tahnoon Building', const TahnoonBuildingScreen()),
                _buildTile(context, Icons.arrow_right, 'Electra Building', const ElectraBuildingScreen()),
                _buildTile(context, Icons.arrow_right, 'Hamdan Sultan', const HamdanSultanScreen()),
                _buildTile(context, Icons.arrow_right, 'Hamdan Offices', const HamdanOfficesScreen()),
                _buildTile(context, Icons.arrow_right, 'Big Mart', const BigMartScreen()),
                _buildTile(context, Icons.arrow_right, 'Tourist Club', const TouristClubScreen()),
                _buildTile(context, Icons.arrow_right, 'Sharjah Bank', const SharjahBankScreen()),
                _buildTile(context, Icons.arrow_right, 'MBZ Building', const MbzBuildingScreen()),
                _buildTile(context, Icons.arrow_right, 'Shahama Building', const AlShahamaScreen()),
                _buildTile(context, Icons.arrow_right, 'Al Raha', const AlRahaScreen()),
                _buildTile(context, Icons.arrow_right, 'Villa Albateen', const VillaAlbateenScreen()),
                _buildTile(context, Icons.arrow_right, 'Salam Flats', const SalamFlatsScreen()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(BuildContext context, IconData icon, String label, Widget screen) {
    return InkWell(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
