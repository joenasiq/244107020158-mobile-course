# Ringkasan Metrik Profiling

Dihasilkan oleh `dart run tool/perf_summary.dart`. Angka adalah **median** dari 3 run before dan 3 run after.

| Metrik | Before | After | Delta | Delta % |
| --- | ---: | ---: | ---: | ---: |
| `frame_count` | 512.000 | 514.000 | 2.000 | 0.4% |
| `average_frame_build_time_millis` | 0.665 | 0.747 | 0.082 | 12.3% |
| `90th_percentile_frame_build_time_millis` | 0.721 | 0.798 | 0.077 | 10.7% |
| `99th_percentile_frame_build_time_millis` | 6.528 | 7.421 | 0.893 | 13.7% |
| `worst_frame_build_time_millis` | 53.985 | 71.173 | 17.188 | 31.8% |
| `missed_frame_build_budget_count` | 2.000 | 2.000 | 0.000 | 0.0% |
| `average_frame_rasterizer_time_millis` | 6.186 | 6.028 | -0.158 | -2.6% |
| `90th_percentile_frame_rasterizer_time_millis` | 16.287 | 16.263 | -0.024 | -0.1% |
| `worst_frame_rasterizer_time_millis` | 137.410 | 94.222 | -43.188 | -31.4% |
| `missed_frame_rasterizer_budget_count` | 56.000 | 59.000 | 3.000 | 5.4% |
| `new_gen_gc_count` | 38.000 | 24.000 | -14.000 | -36.8% |
| `old_gen_gc_count` | 8.000 | 6.000 | -2.000 | -25.0% |
