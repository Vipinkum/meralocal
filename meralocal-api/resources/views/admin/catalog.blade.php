@extends('admin.layout')
@section('title', 'Categories and villages')
@section('content')
<div class="glass">
<h2 style="margin-top:0">Categories</h2>
<table>
<tr><th>Name</th><th>Hindi</th><th>Default rate per day</th><th>Active</th><th></th></tr>
@foreach ($categories as $c)
<tr>
<td>{{ $c->name_en }}
<form id="cat-{{ $c->id }}" method="post" action="{{ route('admin.categories.update', $c) }}">@csrf @method('PUT')</form></td>
<td>{{ $c->name_hi }}</td>
<td><input form="cat-{{ $c->id }}" type="number" name="default_daily_rate" value="{{ $c->default_daily_rate }}" min="0" max="10000" style="width:110px" aria-label="Default rate for {{ $c->name_en }}"></td>
<td><input form="cat-{{ $c->id }}" type="checkbox" name="is_active" value="1" {{ $c->is_active ? 'checked' : '' }} aria-label="{{ $c->name_en }} active"></td>
<td><button form="cat-{{ $c->id }}" class="btn" type="submit">Save</button></td>
</tr>
@endforeach
</table>
</div>

<div class="glass">
<h2 style="margin-top:0">Villages</h2>
<form method="post" action="{{ route('admin.villages.store') }}" style="margin-bottom:12px">
@csrf
<input type="text" name="name_en" placeholder="Name in English" required aria-label="Village name in English">
<input type="text" name="name_hi" placeholder="हिन्दी नाम" required aria-label="Village name in Hindi">
<button class="btn" type="submit">Add village</button>
</form>
@error('name_en')<div class="err">{{ $message }}</div>@enderror
@error('name_hi')<div class="err">{{ $message }}</div>@enderror
<table>
<tr><th>English</th><th>Hindi</th><th>District</th></tr>
@foreach ($villages as $v)
<tr><td>{{ $v->name_en }}</td><td>{{ $v->name_hi }}</td><td>{{ $v->district }}</td></tr>
@endforeach
</table>
</div>
@endsection
