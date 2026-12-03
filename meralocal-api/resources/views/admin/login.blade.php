@extends('admin.layout')
@section('title', 'Admin login')
@section('content')
<div class="glass" style="max-width:380px;margin:80px auto">
<h1 style="margin:0 0 4px">Mera Local</h1>
<p style="margin:0 0 16px;color:var(--muted)">Admin login</p>
<form method="post" action="{{ route('admin.login.post') }}">
@csrf
<p><label for="email">Email</label><br><input id="email" type="email" name="email" value="{{ old('email') }}" required autofocus style="width:100%"></p>
<p><label for="password">Password</label><br><input id="password" type="password" name="password" required style="width:100%"></p>
@error('email')<div class="err">{{ $message }}</div>@enderror
<p><label><input type="checkbox" name="remember" value="1"> Remember me</label></p>
<button class="btn" type="submit" style="width:100%">Log in</button>
</form>
</div>
@endsection
