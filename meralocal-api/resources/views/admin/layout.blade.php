<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>@yield('title', 'Mera Local Admin')</title>
<style>
:root{--green:#123B32;--orange:#F4A340;--ink:#263238;--muted:#5B6B66}
*{box-sizing:border-box}
body{margin:0;font-family:system-ui,-apple-system,"Segoe UI",sans-serif;color:var(--ink);min-height:100vh;
background:radial-gradient(circle at 90% 0,rgba(244,163,64,.35),transparent 40%),radial-gradient(circle at 0 70%,rgba(31,122,99,.25),transparent 45%),linear-gradient(180deg,#EAF1ED,#F9EEDC)}
header.top{background:linear-gradient(160deg,#1D6150,#123B32 60%,#0B2822);color:#fff;padding:14px 24px;display:flex;flex-wrap:wrap;gap:16px;align-items:center}
header.top strong{font-size:18px;margin-right:12px}
header.top a{color:#C9DDD6;text-decoration:none;font-weight:600;padding:8px 12px;border-radius:10px}
header.top a.on,header.top a:hover{background:rgba(255,255,255,.15);color:#fff}
header.top form{margin-left:auto}
main{max-width:1100px;margin:24px auto;padding:0 16px}
.glass{background:rgba(255,255,255,.6);backdrop-filter:blur(16px);-webkit-backdrop-filter:blur(16px);border:1px solid rgba(255,255,255,.8);border-radius:18px;box-shadow:0 10px 28px rgba(18,59,50,.1);padding:18px;margin-bottom:18px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:14px}
.stat b{display:block;font-size:30px}.stat span{color:var(--muted);font-weight:600;font-size:14px}
table{width:100%;border-collapse:collapse}th,td{text-align:left;padding:10px 8px;border-bottom:1px solid rgba(0,0,0,.07);vertical-align:top;font-size:14px}
th{color:var(--muted);font-size:12px;text-transform:uppercase;letter-spacing:.04em}
.btn{border:0;border-radius:10px;padding:8px 14px;font-weight:700;cursor:pointer;background:var(--orange);color:var(--ink)}
.btn.alt{background:#fff;border:1.5px solid #CFCBBB}
.chip{display:inline-block;padding:3px 10px;border-radius:999px;font-size:12px;font-weight:700;background:#E4EFEA;color:#14633E}
.chip.warn{background:#FBE3BC;color:#6B4200}
input[type=text],input[type=email],input[type=password],input[type=number]{padding:9px 10px;border-radius:10px;border:1.5px solid #CFCBBB;font:inherit}
.flash{background:#DDF1E6;color:#14633E;padding:10px 14px;border-radius:12px;margin-bottom:14px;font-weight:600}
.err{color:#9B1C1C;font-size:13px;margin:6px 0}
.tabs a{margin-right:8px;text-decoration:none;color:var(--green);font-weight:700}
.tabs a.on{text-decoration:underline}
</style>
</head>
<body>
@auth
<header class="top">
<strong>Mera Local</strong>
<a href="{{ route('admin.dashboard') }}" class="{{ request()->routeIs('admin.dashboard') ? 'on' : '' }}">Dashboard</a>
<a href="{{ route('admin.workers') }}" class="{{ request()->routeIs('admin.workers') ? 'on' : '' }}">Workers</a>
<a href="{{ route('admin.bookings') }}" class="{{ request()->routeIs('admin.bookings') ? 'on' : '' }}">Bookings</a>
<a href="{{ route('admin.catalog') }}" class="{{ request()->routeIs('admin.catalog') ? 'on' : '' }}">Categories and villages</a>
<form method="post" action="{{ route('admin.logout') }}">@csrf<button class="btn alt" type="submit">Log out</button></form>
</header>
@endauth
<main>
@if (session('status'))<div class="flash">{{ session('status') }}</div>@endif
@yield('content')
</main>
</body>
</html>
