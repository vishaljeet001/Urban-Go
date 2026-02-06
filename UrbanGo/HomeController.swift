import UIKit
import MapKit
import CoreLocation
import FirebaseDatabase
import FirebaseAuth

class HomeController: UIViewController {

    // MARK: - Properties
    private let mapView = MKMapView()
    private let locationManager = CLLocationManager()

    private let dimmingView: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor.black.withAlphaComponent(0.0)
        v.alpha = 0.0
        v.isHidden = true
        return v
    }()
    private let menuWidth: CGFloat = 280
    private let menuContainer = UIView()
    private let menuTableView = UITableView(frame: .zero, style: .plain)
    private let menuItems: [String] = ["My Trips", "Payment", "Settings", "My Account", "Logout"]

    // MARK: - Constraint property for the menu
    var menuLeadingConstraint: NSLayoutConstraint! // Declare a property to hold the leading constraint

    // UI: The "Where to?" input
    private let destinationTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Where to?"
        tf.backgroundColor = .white
        tf.layer.cornerRadius = 5
        tf.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 50)) // padding
        tf.leftViewMode = .always
        // Shadow
        tf.layer.shadowColor = UIColor.black.cgColor
        tf.layer.shadowOpacity = 0.5
        tf.layer.shadowOffset = CGSize(width: 1, height: 1)
        return tf
    }()

    // UI: Request Button
    private let requestButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("CONFIRM URBAN GO", for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.backgroundColor = .black
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        return btn
    }()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        enableLocationServices()
        fetchDrivers()
        requestButton.addTarget(self, action: #selector(handleRequestRide), for: .touchUpInside)
        setupNavigation()
        setupSideMenu()

        // Set the delegate for the destinationTextField
        destinationTextField.delegate = self
    }

    func setupNavigation() {
        navigationItem.title = "Urban Go"
        let menuButton = UIBarButtonItem(image: UIImage(systemName: "line.3.horizontal"), style: .plain, target: self, action: #selector(toggleMenu))
        navigationItem.leftBarButtonItem = menuButton
    }

    func setupSideMenu() {
        // Dimming view overlays the whole screen
        view.addSubview(dimmingView)
        dimmingView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            dimmingView.topAnchor.constraint(equalTo: view.topAnchor),
            dimmingView.leftAnchor.constraint(equalTo: view.leftAnchor),
            dimmingView.rightAnchor.constraint(equalTo: view.rightAnchor),
            dimmingView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        let tap = UITapGestureRecognizer(target: self, action: #selector(toggleMenu))
        dimmingView.addGestureRecognizer(tap)

        // Menu container slides in from left
        menuContainer.backgroundColor = .systemBackground
        menuContainer.layer.shadowColor = UIColor.black.cgColor
        menuContainer.layer.shadowOpacity = 0.2
        menuContainer.layer.shadowRadius = 8
        view.addSubview(menuContainer)
        menuContainer.translatesAutoresizingMaskIntoConstraints = false

        // Position off-screen initially and store the constraint
        menuLeadingConstraint = menuContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: -menuWidth)
        NSLayoutConstraint.activate([
            menuLeadingConstraint, // Activate the stored constraint
            menuContainer.widthAnchor.constraint(equalToConstant: menuWidth),
            menuContainer.topAnchor.constraint(equalTo: view.topAnchor),
            menuContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Table view inside menu
        menuTableView.backgroundColor = .clear
        menuTableView.separatorInset = .zero
        menuTableView.tableFooterView = UIView()
        menuTableView.dataSource = self
        menuTableView.delegate = self
        menuContainer.addSubview(menuTableView)
        menuTableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            menuTableView.topAnchor.constraint(equalTo: menuContainer.safeAreaLayoutGuide.topAnchor),
            menuTableView.leftAnchor.constraint(equalTo: menuContainer.leftAnchor),
            menuTableView.rightAnchor.constraint(equalTo: menuContainer.rightAnchor),
            menuTableView.bottomAnchor.constraint(equalTo: menuContainer.bottomAnchor)
        ])
    }

    @objc func toggleMenu() {
        let isMenuOpen = menuLeadingConstraint.constant == 0 // Check if the menu is currently open

        if isMenuOpen {
            // Close the menu
            menuLeadingConstraint.constant = -menuWidth
            UIView.animate(withDuration: 0.25, animations: {
                self.view.layoutIfNeeded()
                self.dimmingView.alpha = 0.0
            }, completion: { _ in
                self.dimmingView.isHidden = true
            })
        } else {
            // Open the menu
            dimmingView.isHidden = false
            menuLeadingConstraint.constant = 0
            UIView.animate(withDuration: 0.25, animations: {
                self.view.layoutIfNeeded()
                self.dimmingView.alpha = 1.0
            })
        }
    }

    // MARK: - Location Services
    func enableLocationServices() {
        locationManager.delegate = self

        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .restricted, .denied:
            break
        case .authorizedAlways, .authorizedWhenInUse:
            locationManager.startUpdatingLocation()
            locationManager.desiredAccuracy = kCLLocationAccuracyBest
        @unknown default:
            break
        }
    }

    // MARK: - API
    func fetchDrivers() {
        // Simulating fetching drivers from Firebase "drivers-online" node
        // In a real app, you would use GeoFire to query by radius
        Database.database().reference().child("drivers-online").observe(.childAdded) { (snapshot) in
            guard let dictionary = snapshot.value as? [String: Any] else { return }
            guard let lat = dictionary["lat"] as? Double else { return }
            guard let lon = dictionary["lon"] as? Double else { return }

            let annotation = MKPointAnnotation()
            annotation.coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            annotation.title = "Urban Go Driver"
            self.mapView.addAnnotation(annotation)
        }
    }

    @objc func handleRequestRide() {
        guard let currentLoc = locationManager.location?.coordinate else { return }
        guard let uid = Auth.auth().currentUser?.uid else { return }

        let rideData: [String: Any] = [
            "uid": uid,
            "lat": currentLoc.latitude,
            "lon": currentLoc.longitude,
            "status": "requested",
            "time": ServerValue.timestamp()
        ]

        // Upload request to Firebase
        Database.database().reference().child("ride-requests").child(uid).updateChildValues(rideData) { (err, ref) in
            if let err = err {
                print("Error requesting ride: \(err)")
                return
            }
            self.requestButton.setTitle("Finding Driver...", for: .normal)
            self.requestButton.backgroundColor = .lightGray
            self.requestButton.isEnabled = false
        }
    }

    @objc func handleSignOut() {
        try? Auth.auth().signOut()
        let nav = UINavigationController(rootViewController: LoginController())
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true, completion: nil)
    }

    // MARK: - UI Configuration
    func configureUI() {
        view.backgroundColor = .white

        // Map Setup
        view.addSubview(mapView)
        mapView.frame = view.frame
        mapView.showsUserLocation = true
        mapView.userTrackingMode = .follow
        mapView.delegate = self

        // Input Field
        view.addSubview(destinationTextField)
        destinationTextField.anchor(top: view.safeAreaLayoutGuide.topAnchor, left: view.leftAnchor, right: view.rightAnchor, paddingTop: 20, paddingLeft: 20, paddingRight: 20, height: 50)

        // Request Button
        view.addSubview(requestButton)
        requestButton.anchor(left: view.leftAnchor, bottom: view.safeAreaLayoutGuide.bottomAnchor, right: view.rightAnchor, paddingLeft: 20, paddingBottom: 20, paddingRight: 20, height: 50)

        // Removed the old logout button from navigationItem.leftBarButtonItem
    }
}

// MARK: - MapView Delegate & Location Delegate
extension HomeController: MKMapViewDelegate, CLLocationManagerDelegate {

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // Center map on user once
        guard let location = locations.first else { return }
        let region = MKCoordinateRegion(center: location.coordinate, span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01))
        mapView.setRegion(region, animated: true)
        manager.stopUpdatingLocation()
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        if annotation is MKUserLocation { return nil }

        // Custom Car Icon for Drivers or for search results
        let identifier = "CustomAnnotation"
        var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView
        if annotationView == nil {
            annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
            annotationView?.canShowCallout = true
            annotationView?.rightCalloutAccessoryView = UIButton(type: .detailDisclosure)
        } else {
            annotationView?.annotation = annotation
        }

        if annotation.title == "Urban Go Driver" {
            annotationView?.glyphImage = UIImage(systemName: "car.fill")
            annotationView?.markerTintColor = .black
        } else { // Assuming other annotations are search results
            annotationView?.glyphImage = UIImage(systemName: "mappin.and.ellipse")
            annotationView?.markerTintColor = .systemBlue
        }
        return annotationView
    }

    func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl) {
        if let annotation = view.annotation as? MKPointAnnotation, let coordinate = view.annotation?.coordinate {
            // Here you can handle what happens when the info button on a search result is tapped
            // For example, you could show a detail view or initiate navigation.
            print("Tapped info button for: \(annotation.title ?? "Unknown Location") at \(coordinate.latitude), \(coordinate.longitude)")
            // You might want to set this as the ride destination
            destinationTextField.text = annotation.title // Set the selected place as the destination
            mapView.removeAnnotations(mapView.annotations.filter({ $0 is MKPointAnnotation && $0.title != "Urban Go Driver" })) // Clear other search result annotations
            mapView.addAnnotation(annotation) // Re-add only the selected annotation if desired, or keep it.
        }
    }
}

// MARK: - UITextFieldDelegate for location search
extension HomeController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder() // Dismiss the keyboard

        guard let searchText = textField.text, !searchText.isEmpty else { return true }

        // Clear existing search result annotations (but keep driver annotations)
        let existingAnnotations = mapView.annotations.filter({ !($0 is MKUserLocation) && $0.title != "Urban Go Driver" })
        mapView.removeAnnotations(existingAnnotations)


        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = searchText
        request.region = mapView.region // Limit search to the current map region for better relevance

        let search = MKLocalSearch(request: request)
        search.start { (response, error) in
            guard let response = response, error == nil else {
                print("Error searching for location: \(error?.localizedDescription ?? "Unknown error")")
                // Optionally show an alert to the user
                let alert = UIAlertController(title: "Search Error", message: "Could not find location. Please try again.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
                self.present(alert, animated: true, completion: nil)
                return
            }

            for item in response.mapItems {
                let annotation = MKPointAnnotation()
                annotation.coordinate = item.placemark.coordinate
                annotation.title = item.name
                annotation.subtitle = item.placemark.title // Use placemark.title for more descriptive subtitle
                self.mapView.addAnnotation(annotation)
            }

            // Optionally, zoom to the first result or center on all results
            if let firstItem = response.mapItems.first {
                let span = MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                let region = MKCoordinateRegion(center: firstItem.placemark.coordinate, span: span)
                self.mapView.setRegion(region, animated: true)
            }
        }
        return true
    }
}

extension HomeController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { menuItems.count }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell") ?? UITableViewCell(style: .default, reuseIdentifier: "cell")
        cell.textLabel?.text = menuItems[indexPath.row]
        cell.imageView?.image = {
            switch menuItems[indexPath.row] {
            case "My Trips": return UIImage(systemName: "clock")
            case "Payment": return UIImage(systemName: "creditcard")
            case "Settings": return UIImage(systemName: "gearshape")
            case "My Account": return UIImage(systemName: "person.circle")
            case "Logout": return UIImage(systemName: "arrow.backward.square")
            default: return nil
            }
        }()
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = menuItems[indexPath.row]
        toggleMenu() // Close the menu when an item is selected
        switch item {
        case "Logout":
            handleSignOut()
        case "My Trips":
            let vc = UIViewController(); vc.view.backgroundColor = .systemBackground; vc.title = "My Trips"; navigationController?.pushViewController(vc, animated: true)
        case "Payment":
            let vc = UIViewController(); vc.view.backgroundColor = .systemBackground; vc.title = "Payment"; navigationController?.pushViewController(vc, animated: true)
        case "Settings":
            let vc = UIViewController(); vc.view.backgroundColor = .systemBackground; vc.title = "Settings"; navigationController?.pushViewController(vc, animated: true)
        case "My Account":
            let vc = UIViewController(); vc.view.backgroundColor = .systemBackground; vc.title = "My Account"; navigationController?.pushViewController(vc, animated: true)
        default: break
        }
    }
}
