extends RefCounted

enum Status { IDLE, CHECKING, MAPPED, MAPPED_NO_PUBLIC_IP, UNAVAILABLE }

const DISCOVERY_MS: int = 1200

static var _router_lock := Mutex.new()
static var _owners: Dictionary = {}

var _port: int
var _upnp: UPNP
var _lock := Mutex.new()
var _cancelled: bool
var _mapped: bool
var _result: Dictionary = {}


func start(port: int, discover: Callable) -> void:
	_port = port
	var mapping: RefCounted = self
	_run_background(func() -> void: mapping._map(discover))


func take_result() -> Dictionary:
	_lock.lock()
	var result: Dictionary = _result
	_result = {}
	_lock.unlock()
	return result


func close() -> void:
	_lock.lock()
	_cancelled = true
	var mapped: bool = _mapped
	_mapped = false
	_lock.unlock()
	if mapped:
		var mapping: RefCounted = self
		_run_background(func() -> void: mapping._unmap())


func _map(discover: Callable) -> void:
	_router_lock.lock()
	_lock.lock()
	var cancelled: bool = _cancelled
	_lock.unlock()
	if cancelled:
		_router_lock.unlock()
		return
	_upnp = UPNP.new()
	var result := {"address": "", "message": "UPnP : aucun routeur compatible trouvé.",
		"status": Status.UNAVAILABLE}
	var mapped: bool = false
	if discover.call(_upnp) == UPNP.UPNP_RESULT_SUCCESS and _upnp.get_gateway() != null and _upnp.get_gateway().is_valid_gateway():
		var error: int = _upnp.add_port_mapping(_port, _port, "Exodia", "UDP")
		if error == UPNP.UPNP_RESULT_SUCCESS:
			mapped = true
			_owners[_port] = get_instance_id()
			var address: String = _upnp.query_external_address()
			if _is_public_ipv4(address):
				result = {"address": address, "message": "UPnP : port UDP %d ouvert ; adresse publique détectée." % _port,
					"status": Status.MAPPED}
			else:
				result.message = "UPnP : port UDP ouvert, mais le routeur n’a pas fourni d’adresse IPv4 publique."
				result.status = Status.MAPPED_NO_PUBLIC_IP
		else:
			result.message = "UPnP : le routeur a refusé l’ouverture du port UDP (code %d)." % error
	_lock.lock()
	cancelled = _cancelled
	if not cancelled:
		_mapped = mapped
		_result = result
	_lock.unlock()
	if cancelled and mapped:
		_delete_owned_mapping()
	_router_lock.unlock()


func _unmap() -> void:
	_router_lock.lock()
	_delete_owned_mapping()
	_router_lock.unlock()


func _delete_owned_mapping() -> void:
	if _owners.get(_port) == get_instance_id():
		_upnp.delete_port_mapping(_port, "UDP")
		_owners.erase(_port)


static func _run_background(work: Callable) -> void:
	var task: Array[int] = []
	var run := func() -> void:
		work.call()
		var reap := func() -> void: WorkerThreadPool.wait_for_task_completion(task[0])
		reap.call_deferred()
	task.append(WorkerThreadPool.add_task(run))


static func _is_public_ipv4(address: String) -> bool:
	if not address.is_valid_ip_address() or ":" in address:
		return false
	var octets: PackedStringArray = address.split(".")
	var first: int = octets[0].to_int()
	var second: int = octets[1].to_int()
	var third: int = octets[2].to_int()
	return first not in [0, 10, 127] and first < 224 \
		and not (first == 100 and second >= 64 and second <= 127) \
		and not (first == 169 and second == 254) \
		and not (first == 172 and second >= 16 and second <= 31) \
		and not (first == 192 and (second == 168 or (second == 0 and third in [0, 2]))) \
		and not (first == 198 and (second in [18, 19] or (second == 51 and third == 100))) \
		and not (first == 203 and second == 0 and third == 113)
