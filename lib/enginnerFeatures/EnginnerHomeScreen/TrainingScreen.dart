import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/widgets/CommonWidget.dart';

class EngTrainingscreen extends StatefulWidget {
  const EngTrainingscreen({super.key});

  @override
  State<EngTrainingscreen> createState() => _TrainingscreenState();
}

class _TrainingscreenState extends State<EngTrainingscreen> {
  static const _materials = <_TrainingItem>[
    _TrainingItem(
      product: 'EMS',
      title: 'Lithoclast Master / L II',
      type: 'PDF',
      detail:
          'PM checklist: electrical, pneumatic, Lithovac and ultrasound modality. Record impulse count and software version.',
    ),
    _TrainingItem(
      product: 'LISA',
      title: 'Revolix / Sphinx / Sphinx Jr',
      type: 'Video',
      detail:
          'Laser safety, fibre inspection, cooling circuit, desiccant colour and output-power check at 10 / 50 / 100%.',
    ),
    _TrainingItem(
      product: 'Dornier',
      title: 'Delta III / Sigma / H35',
      type: 'PDF',
      detail:
          'ESWL setup, coupling, treatment head alignment and water-circuit maintenance for the visit.',
    ),
    _TrainingItem(
      product: 'Trilogy',
      title: 'ESWL Trilogy',
      type: 'Brochure',
      detail:
          'Product overview, accessories list and on-site checks before starting a PMS visit.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
        itemCount: _materials.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Text(
              'Training',
              style: GoogleFonts.roboto(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            );
          }
          return _card(_materials[i - 1]);
        },
      ),
    );
  }

  Widget _card(_TrainingItem item) {
    return InkWell(
      onTap: () => _openDetails(item),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: CommonStyles.listingPanel(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(6),
              child: Image.asset(AppImagePaths.applogo, fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: GoogleFonts.roboto(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      _chip(item.type),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.product,
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.detail,
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      height: 1.35,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white54),
      ),
      child: Text(
        type,
        style: GoogleFonts.roboto(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Future<void> _openDetails(_TrainingItem item) async {
    await showModalBottomSheet<void>(
      useSafeArea: true,
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 3,
                    width: 70,
                    decoration: BoxDecoration(
                      color: AppColors.hwSlate200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  item.title,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
                const SizedBox(height: 10),
                _kv('Product', item.product),
                _kv('Material', item.type),
                const SizedBox(height: 8),
                Text(
                  'Details',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hwSlate,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.detail,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.hwSlate900,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.hwSlate,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainingItem {
  final String product;
  final String title;
  final String type;
  final String detail;

  const _TrainingItem({
    required this.product,
    required this.title,
    required this.type,
    required this.detail,
  });
}
