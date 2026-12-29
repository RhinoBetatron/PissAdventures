class_name BillPayment extends Node2D

## The Final Bill's offer at half health: walk onto it to pay all your
## coupons (at least the bill's minimum) and end the fight on the spot.

const FONT: Font = preload("res://Assets/Font/tinypixel.otf")
const COLLECT_DISTANCE: float = 12.0
## seconds between "need more coupons" messages
const COMPLAIN_COOLDOWN: float = 1.0

var bill: FinalBill
var time_left: float
var complain_timer: float = 0.0

static func create(_bill: FinalBill) -> BillPayment:
	var payment := BillPayment.new()
	payment.bill = _bill
	payment.time_left = _bill.payment_window
	return payment

func _ready() -> void:
	# above the boss, which may be standing on it
	z_index = 3

func _physics_process(delta: float) -> void:
	time_left = maxf(time_left - delta, 0.0)
	complain_timer = maxf(complain_timer - delta, 0.0)
	queue_redraw()
	if !is_instance_valid(bill):
		queue_free()
		return
	for player in PlayerRegistry.get_living_players():
		if global_position.distance_to(player.global_position) < COLLECT_DISTANCE:
			try_pay(player)
			return

func try_pay(player: Player) -> bool:
	if is_queued_for_deletion(): return false
	if RunState.coupons < bill.min_payment:
		if complain_timer <= 0.0:
			complain_timer = COMPLAIN_COOLDOWN
			Audio.play(&"deny")
			DamageNumbers.display_text("NEED %d COUPONS" % bill.min_payment, player.global_position + Vector2(0, -16), Color("#f66"))
		return false
	var paid: int = RunState.coupons
	RunState.spend_coupons(paid)
	DamageNumbers.display_text("-%d COUPONS" % paid, player.global_position + Vector2(0, -16), Color("#fbf236"))
	bill.pay_off()
	queue_free()
	return true

func _draw() -> void:
	var share: float = time_left / bill.payment_window if is_instance_valid(bill) else 0.0
	draw_circle(Vector2.ZERO, 9.0, Color(0.6, 0.9, 0.35, 0.3))
	# the ring shrinks as the offer runs out
	draw_arc(Vector2.ZERO, 11.0, -PI / 2.0, -PI / 2.0 + TAU * share, 24, Color("#9be35a"), 1.5)
	var price: int = bill.get_payment_price() if is_instance_valid(bill) else 0
	draw_string(FONT, Vector2(-30, -16), "PAY %d" % price, HORIZONTAL_ALIGNMENT_CENTER, 60, 8, Color("#9be35a"))
	draw_string(FONT, Vector2(-30, 22), "TO SKIP", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, Color("#9be35a"))
