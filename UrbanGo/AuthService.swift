import Firebase
import FirebaseAuth
import FirebaseDatabase

struct AuthService {
    static let shared = AuthService()
    
    func loginUser(withEmail email: String, password: String, completion: @escaping(Result<String, Error>) -> Void) {
        Auth.auth().signIn(withEmail: email, password: password) { (result, error) in
            if let error = error {
                completion(.failure(error))
                return
            }
            completion(.success("Logged In Successfully"))
        }
    }
    
    func registerUser(withEmail email: String, password: String, fullname: String, completion: @escaping(Result<String, Error>) -> Void) {
        Auth.auth().createUser(withEmail: email, password: password) { (result, error) in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let uid = result?.user.uid else { return }
            
            let values = ["email": email, "fullname": fullname, "accountType": "rider"] as [String : Any]
            
            Database.database().reference().child("users").child(uid).updateChildValues(values) { (error, ref) in
                completion(.success(uid))
            }
        }
    }
}
