@extends('admin.layout')
@section('title', 'Bookings')
@section('content')
<div class="glass">
<div class="tabs" style="margin-bottom:12px">
@foreach (['all','pending','confirmed','in_progress','completed','cancelled','rejected'] as $s)
<a href="{{ route('admin.bookings', ['status' => $s]) }}" class="{{ $status === $s ? 'on' : '' }}">{{ ucfirst(str_replace('_',' ',$s)) }}</a>
@endforeach
</div>
<table>
<tr><th>#</th><th>Customer</th><th>Service</th><th>Where</th><th>Start</th><th>Days</th><th>Workers</th><th>Amount</th><th>Status</th></tr>
@forelse ($bookings as $b)
<tr>
<td>{{ $b->id }}</td>
<td>{{ $b->customer?->name }}<br><small>{{ $b->customer?->phone }}</small></td>
<td>{{ $b->items->map(fn ($i) => $i->quantity.' '.$i->category?->name_en)->implode(', ') }}</td>
<td>{{ $b->village?->name_en }} {{ $b->address_text }}</td>
<td>{{ $b->start_date->format('d M Y') }} {{ $b->start_time }}</td>
<td>{{ $b->days }}</td>
<td>{{ $b->workers->pluck('name')->implode(', ') ?: '-' }}</td>
<td>₹{{ number_format($b->estimated_amount) }}</td>
<td><span class="chip">{{ $b->status }}</span></td>
</tr>
@empty
<tr><td colspan="9">No bookings.</td></tr>
@endforelse
</table>
{{ $bookings->links() }}
</div>
@endsection
