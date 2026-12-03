@extends('admin.layout')
@section('title', 'Dashboard')
@section('content')
<div class="grid">
<div class="glass stat"><b>{{ $customers }}</b><span>Customers</span></div>
<div class="glass stat"><b>{{ $workers }}</b><span>Workers</span></div>
<div class="glass stat"><b>{{ $pendingWorkers }}</b><span>Workers waiting for approval</span></div>
@foreach (['pending','confirmed','in_progress','completed'] as $s)
<div class="glass stat"><b>{{ $bookingsByStatus[$s] ?? 0 }}</b><span>{{ ucfirst(str_replace('_',' ',$s)) }} bookings</span></div>
@endforeach
</div>

<div class="glass">
<h2 style="margin-top:0">Latest bookings</h2>
<table>
<tr><th>#</th><th>Customer</th><th>Service</th><th>Start</th><th>Amount</th><th>Status</th></tr>
@forelse ($latestBookings as $b)
<tr>
<td>{{ $b->id }}</td>
<td>{{ $b->customer?->name }}</td>
<td>{{ $b->items->map(fn ($i) => $i->quantity.' '.$i->category?->name_en)->implode(', ') }}</td>
<td>{{ $b->start_date->format('d M Y') }}</td>
<td>₹{{ number_format($b->estimated_amount) }}</td>
<td><span class="chip">{{ $b->status }}</span></td>
</tr>
@empty
<tr><td colspan="6">No bookings yet.</td></tr>
@endforelse
</table>
</div>
@endsection
