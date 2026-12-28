<div dir="rtl">

# github-easier

دستورهای کوتاه گیت برای bash، zsh و Oh My Zsh. ([English](README.md))

## نصب

فقط یک دستور. شل شما را خودش تشخیص می‌دهد:

```bash
curl -fsSL https://raw.githubusercontent.com/premier213/github-easier/main/install.sh | bash
```

بعد یک ترمینال جدید باز کنید و `github-easier help` را بزنید.

### نصب دستی در Oh My Zsh

۱. پلاگین را در پوشه‌ی پلاگین‌ها clone کنید:

```bash
git clone https://github.com/premier213/github-easier.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/github-easier
```

۲. اسمش را در `~/.zshrc` بعد از `git` اضافه کنید:

```zsh
plugins=(git github-easier)
```

۳. یک ترمینال جدید باز کنید.

## استفاده

داخل یک مخزن، هر دستور روی همان مخزن اجرا می‌شود. در پوشه‌ای که چند مخزن دارد، روی همه‌ی آن‌ها اجرا می‌شود.

| دستور | کار |
| --- | --- |
| `gfa` | گرفتن آخرین وضعیت همه‌ی remoteها (fetch) |
| `gpl` | گرفتن تغییرات (pull) |
| `gps` | فرستادن همه‌ی branchها (push) |
| `gcg` | ساخت پیام commit با هوش مصنوعی، نمایش، پرسیدن و commit همه‌ی تغییرات |
| `gcg -n` | فقط نمایش پیام |
| `gcg -y` | commit بدون پرسیدن |
| `gcg -p agy` | استفاده از Antigravity به‌جای Claude |
| `github-easier help` | راهنما |
| `github-easier update` | به‌روزرسانی |

نمونه‌ی کار روزمره:

```bash
cd ~/projects/my-app
gcg
gps
```

`gcg` پیام را طبق Conventional Commits بررسی می‌کند و هیچ‌وقت push نمی‌کند. متن تغییرات شما برای سرویس هوش مصنوعی فرستاده می‌شود. قبل از استفاده باید وارد یکی از این‌ها شده باشید:

- Claude: دستور `claude auth login`
- Antigravity: دستور `agy login` (به `jq` هم نیاز دارد)

تنظیمات در [README انگلیسی](README.md#settings) آمده‌اند.

## حذف

خط‌های `github-easier` را از `~/.zshrc` یا `~/.bashrc` پاک کنید و بعد این پوشه را حذف کنید:

- Oh My Zsh: پوشه‌ی `~/.oh-my-zsh/custom/plugins/github-easier`
- bash یا zsh ساده: پوشه‌ی `~/.github-easier`

</div>
