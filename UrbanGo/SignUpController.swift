//
//  SignUpController.swift
//  UrbanGo
//
//  Created by Vishal Jeet on 11/01/26.
//


import UIKit
import Firebase

class SignUpController: UIViewController {
    
    // MARK: - Properties
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "URBAN GO"
        label.font = UIFont(name: "Avenir-Light", size: 36)
        label.textColor = UIColor(white: 1, alpha: 0.8)
        return label
    }()
    
    private lazy var emailContainer: UIView = {
        let view = UIView()
        let tf = UITextField().styleTextField(placeholder: "Email")
        self.emailTextField = tf
        view.addSubview(tf)
        tf.anchor(top: view.topAnchor, left: view.leftAnchor, bottom: view.bottomAnchor, right: view.rightAnchor, paddingLeft: 8)
        let separator = UIView()
        separator.backgroundColor = .lightGray
        view.addSubview(separator)
        separator.anchor(left: view.leftAnchor, bottom: view.bottomAnchor, right: view.rightAnchor, height: 0.75)
        return view
    }()
    
    private lazy var fullnameContainer: UIView = {
        let view = UIView()
        let tf = UITextField().styleTextField(placeholder: "Full Name")
        self.fullnameTextField = tf
        view.addSubview(tf)
        tf.anchor(top: view.topAnchor, left: view.leftAnchor, bottom: view.bottomAnchor, right: view.rightAnchor, paddingLeft: 8)
        let separator = UIView()
        separator.backgroundColor = .lightGray
        view.addSubview(separator)
        separator.anchor(left: view.leftAnchor, bottom: view.bottomAnchor, right: view.rightAnchor, height: 0.75)
        return view
    }()
    
    private lazy var passwordContainer: UIView = {
        let view = UIView()
        let tf = UITextField().styleTextField(placeholder: "Password", isSecure: true)
        self.passwordTextField = tf
        view.addSubview(tf)
        tf.anchor(top: view.topAnchor, left: view.leftAnchor, bottom: view.bottomAnchor, right: view.rightAnchor, paddingLeft: 8)
        let separator = UIView()
        separator.backgroundColor = .lightGray
        view.addSubview(separator)
        separator.anchor(left: view.leftAnchor, bottom: view.bottomAnchor, right: view.rightAnchor, height: 0.75)
        return view
    }()
    
    private var emailTextField: UITextField?
    private var fullnameTextField: UITextField?
    private var passwordTextField: UITextField?
    
    private let signUpButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Sign Up", for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = .urbanGoBlue
        button.layer.cornerRadius = 5
        button.heightAnchor.constraint(equalToConstant: 50).isActive = true
        button.titleLabel?.font = UIFont.boldSystemFont(ofSize: 20)
        return button
    }()
    
    private let alreadyHaveAccountButton: UIButton = {
        let button = UIButton(type: .system)
        let attributedTitle = NSMutableAttributedString(string: "Already have an account?  ", attributes: [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 16), NSAttributedString.Key.foregroundColor: UIColor.lightGray])
        attributedTitle.append(NSAttributedString(string: "Log In", attributes: [NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 16), NSAttributedString.Key.foregroundColor: UIColor.urbanGoBlue]))
        button.setAttributedTitle(attributedTitle, for: .normal)
        return button
    }()
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .urbanGoBlack
        configureUI()
        signUpButton.addTarget(self, action: #selector(handleSignUp(_:)), for: .touchUpInside)
        alreadyHaveAccountButton.addTarget(self, action: #selector(handleShowLogin(_:)), for: .touchUpInside)
    }
    
    // MARK: - Selectors
    @objc func handleShowLogin(_ sender: Any) {
        navigationController?.popViewController(animated: true)
    }
    
    @objc func handleSignUp(_ sender: Any) {
        guard let email = emailTextField?.text else { return }
        guard let password = passwordTextField?.text else { return }
        guard let fullname = fullnameTextField?.text else { return }
        
        AuthService.shared.registerUser(withEmail: email, password: password, fullname: fullname) { (result) in
            switch result {
            case .success(let uid):
                print("Successfully registered user with uid: \(uid)")
                // Dismiss login flow and show Home
                // Find the key window from the connected scenes (iOS 13+)
                guard
                    let windowScene = UIApplication.shared.connectedScenes
                        .compactMap({ $0 as? UIWindowScene })
                        .first,
                    let window = windowScene.windows.first(where: { $0.isKeyWindow })
                else { return }
                guard let nav = window.rootViewController as? UINavigationController else { return }
                nav.present(UINavigationController(rootViewController: HomeController()), animated: true, completion: nil)
                
            case .failure(let error):
                print("Registration error: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Helper Functions
    func configureUI() {
        view.addSubview(titleLabel)
        titleLabel.anchor(top: view.safeAreaLayoutGuide.topAnchor, paddingTop: 40)
        titleLabel.centerX(inView: view)
        
        let stack = UIStackView(arrangedSubviews: [emailContainer, fullnameContainer, passwordContainer, signUpButton])
        stack.axis = .vertical
        stack.distribution = .fillEqually
        stack.spacing = 24
        
        view.addSubview(stack)
        stack.anchor(top: titleLabel.bottomAnchor, left: view.leftAnchor, right: view.rightAnchor, paddingTop: 40, paddingLeft: 16, paddingRight: 16)
        
        view.addSubview(alreadyHaveAccountButton)
        alreadyHaveAccountButton.centerX(inView: view)
        alreadyHaveAccountButton.anchor(bottom: view.safeAreaLayoutGuide.bottomAnchor, height: 32)
    }
}

