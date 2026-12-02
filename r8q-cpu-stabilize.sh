#!/bin/sh
set -eu

# 1. Offline Cortex-A77 Prime & Gold cores (7 -> 4) via PSCI_CPU_OFF (fallback if booted without nr_cpus=4)
for c in 7 6 5 4; do
  if [ -f "/sys/devices/system/cpu/cpu${c}/online" ] && [ "$(cat /sys/devices/system/cpu/cpu${c}/online)" = "1" ]; then
    echo 0 > "/sys/devices/system/cpu/cpu${c}/online"
  fi
done

# 2. Lock Silver Cortex-A55 cluster (policy0) at 1171.2 MHz
p="/sys/devices/system/cpu/cpufreq/policy0"
if [ -d "$p" ]; then
  echo performance > "$p/scaling_governor"
  echo 1171200 > "$p/scaling_min_freq"
  echo 1171200 > "$p/scaling_max_freq"
fi

# 3. Keep SM8250 UFS controller & link permanently active at 300 MHz
for u in /sys/bus/platform/drivers/ufshcd-qcom/*.ufshc; do
  [ -d "$u" ] || continue
  echo on > "$u/power/control"
  echo 0  > "$u/auto_hibern8"
  echo 0  > "$u/clkgate_enable"
done
if [ -f /sys/class/devfreq/1d84000.ufshc/available_governors ] && grep -qw performance /sys/class/devfreq/1d84000.ufshc/available_governors; then
  echo performance > /sys/class/devfreq/1d84000.ufshc/governor || true
fi
if [ -w /sys/class/devfreq/1d84000.ufshc/min_freq ]; then
  echo 300000000 > /sys/class/devfreq/1d84000.ufshc/min_freq
fi
if [ -w /sys/bus/platform/devices/1d84000.ufshc/clkscale_enable ]; then
  echo 0 > /sys/bus/platform/devices/1d84000.ufshc/clkscale_enable
fi

# 4. Route UFS IRQ 147 to CPU 1 (off CPU 0)
if [ -w /proc/irq/147/smp_affinity ]; then
  echo 2 > /proc/irq/147/smp_affinity
fi

# 5. Keep console clean without spamming framebuffer
sysctl -qw kernel.printk="4 4 1 7" || true
