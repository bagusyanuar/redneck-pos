import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:widgetbook/widgetbook.dart';

final WidgetbookComponent rEmptyStateComponent = WidgetbookComponent(
  name: 'REmptyState',
  useCases: [
    WidgetbookUseCase(
      name: 'Empty & Error States',
      builder: (context) {
        final tone = context.knobs.object.dropdown<REmptyStateTone>(
          label: 'Tone',
          options: REmptyStateTone.values,
          labelBuilder: (t) => t.name,
        );
        final isError = tone == REmptyStateTone.error;

        return REmptyState(
          tone: tone,
          title: isError
              ? 'Gagal Memuat Transaksi'
              : 'Belum Ada Menu di Kategori Ini',
          description: isError
              ? 'Database lokal mengalami gangguan sementara. Coba muat ulang.'
              : 'Tambahkan menu F&B pertamamu untuk mulai menerima pesanan.',
          actionLabel: isError ? 'Coba Lagi' : 'Tambah Menu',
          onAction: () {},
        );
      },
    ),
  ],
);
