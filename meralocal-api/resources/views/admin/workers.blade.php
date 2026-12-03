@extends('admin.layout')
@section('title', 'Workers')
@section('content')
<div class="glass">
<div class="tabs" style="margin-bottom:12px">
@foreach (['pending','verified','rejected','all'] as $s)
<a href="{{ route('admin.workers', ['status' => $s]) }}" class="{{ $status === $s ? 'on' : '' }}">{{ ucfirst($s) }}</a>
@endforeach
</div>
<table>
<tr><th>Name</th><th>Phone</th><th>Village</th><th>Skills</th><th>Rate</th><th>Status</th><th></th></tr>
@forelse ($profiles as $p)
<tr>
<td>{{ $p->user?->name }}</td>
<td>{{ $p->user?->phone }}</td>
<td>{{ $p->village?->name_en ?? '-' }}</td>
<td>{{ $p->categories->pluck('name_en')->implode(', ') ?: '-' }}</td>
<td>₹{{ $p->daily_rate }}/day</td>
<td><span class="chip {{ $p->verification_status === 'verified' ? '' : 'warn' }}">{{ $p->verification_status }}</span></td>
<td style="white-space:nowrap">
@if ($p->verification_status !== 'verified')
<form method="post" action="{{ route('admin.workers.verify', $p) }}" style="display:inline">@csrf<button class="btn" type="submit">Verify</button></form>
@endif
@if ($p->verification_status !== 'rejected')
<form method="post" action="{{ route('admin.workers.reject', $p) }}" style="display:inline">@csrf<button class="btn alt" type="submit">Reject</button></form>
@endif
</td>
</tr>
@empty
<tr><td colspan="7">No workers in this list.</td></tr>
@endforelse
</table>
{{ $profiles->links() }}
</div>
@endsection
