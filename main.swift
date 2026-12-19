import UIKit
import WebKit

@main class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = Browser()
        window?.makeKeyAndVisible()
        return true
    }
}
class Browser: UIViewController, WKNavigationDelegate, WKScriptMessageHandler {
    var web: WKWebView!
    var errors: [String] = []
    let query = UITextField()
    let home = URL(string: "https://www.google.com/ai")!
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let js = """
        (function(){
        function def(o,k,v){if(!(k in o))Object.defineProperty(o,k,{value:v,writable:true,configurable:true});}
        def(Array.prototype,'at',function(i){i=Math.trunc(i)||0;return this[i<0?this.length+i:i];});
        def(String.prototype,'at',function(i){i=Math.trunc(i)||0;return this[i<0?this.length+i:i];});
        def(Object,'hasOwn',function(o,k){return Object.prototype.hasOwnProperty.call(o,k);});
        def(Array.prototype,'findLast',function(f,t){for(let i=this.length-1;i>=0;i--)if(f.call(t,this[i],i,this))return this[i];});
        def(Array.prototype,'findLastIndex',function(f,t){for(let i=this.length-1;i>=0;i--)if(f.call(t,this[i],i,this))return i;return -1;});
        def(Promise,'withResolvers',function(){let resolve,reject;let promise=new Promise((a,b)=>{resolve=a;reject=b;});return {promise,resolve,reject};});
        function report(s){try{window.webkit.messageHandlers.diagnostics.postMessage(String(s).slice(0,1500));}catch(e){}}
        window.addEventListener('error',e=>{let src=e.filename||((e.target||{}).src)||''; report((e.message||'Resource error')+' @ '+src.split('?')[0]+' : '+(e.lineno||0)+':'+(e.colno||0));},true);
        window.addEventListener('unhandledrejection',e=>report(e.reason));
        })();
        """
        config.userContentController.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        config.userContentController.add(self, name: "diagnostics")
        web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        web.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
        let bar = UIToolbar()
        bar.items = [UIBarButtonItem(title: "Назад", style: .plain, target: self, action: #selector(back)), UIBarButtonItem(title: "AI", style: .plain, target: self, action: #selector(go)), UIBarButtonItem(barButtonSystemItem: .refresh, target: self, action: #selector(refresh)), UIBarButtonItem(title: "UA", style: .plain, target: self, action: #selector(agent)), UIBarButtonItem(title: "Ошибки", style: .plain, target: self, action: #selector(logs))]
        query.placeholder = "Вопрос для режима ИИ"
        query.borderStyle = .roundedRect
        query.returnKeyType = .search
        query.addTarget(self, action: #selector(send), for: .editingDidEndOnExit)
        let sendButton = UIButton(type: .system)
        sendButton.setTitle("Отправить", for: .normal)
        sendButton.addTarget(self, action: #selector(send), for: .touchUpInside)
        sendButton.setContentHuggingPriority(.required, for: .horizontal)
        let input = UIStackView(arrangedSubviews: [query, sendButton])
        input.spacing = 8
        input.isLayoutMarginsRelativeArrangement = true
        input.layoutMargins = UIEdgeInsets(top: 5, left: 8, bottom: 5, right: 8)
        let stack = UIStackView(arrangedSubviews: [bar,input,web]); stack.axis = .vertical; stack.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(stack)
        NSLayoutConstraint.activate([stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),stack.leadingAnchor.constraint(equalTo: view.leadingAnchor),stack.trailingAnchor.constraint(equalTo: view.trailingAnchor),bar.heightAnchor.constraint(equalToConstant: 44)])
        go()
    }
    @objc func send() {
        guard let text = query.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return }
        query.resignFirstResponder()
        var parts = URLComponents(string: "https://www.google.com/search")!
        parts.queryItems = [URLQueryItem(name: "q", value: text), URLQueryItem(name: "udm", value: "50")]
        if let url = parts.url { web.load(URLRequest(url: url)) }
    }
    @objc func go(){web.load(URLRequest(url: home))}
    @objc func back(){web.goBack()}
    @objc func refresh(){web.reload()}
    @objc func agent(){let a=UIAlertController(title:"User-Agent",message:"Подмена не обновляет WebKit",preferredStyle:.alert); a.addAction(UIAlertAction(title:"Стандартный",style:.default){_ in self.web.customUserAgent=nil;self.go()});a.addAction(UIAlertAction(title:"Safari 18",style:.default){_ in self.web.customUserAgent="Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1";self.go()});a.addAction(UIAlertAction(title:"Отмена",style:.cancel));present(a,animated:true)}
    @objc func logs(){let a=UIAlertController(title:"Диагностика",message:errors.isEmpty ? "Нет зарегистрированных ошибок" : errors.suffix(5).joined(separator:"\n"),preferredStyle:.alert);a.addAction(UIAlertAction(title:"Копировать",style:.default){_ in UIPasteboard.general.string=self.errors.joined(separator:"\n")});a.addAction(UIAlertAction(title:"OK",style:.cancel));present(a,animated:true)}
    func userContentController(_ userContentController: WKUserContentController,didReceive message: WKScriptMessage){if let s=message.body as? String {errors.append(s);if errors.count>100{errors.removeFirst()}}}
    func webView(_ webView: WKWebView,didFailProvisionalNavigation navigation: WKNavigation!,withError error: Error){errors.append(error.localizedDescription)}
    func webView(_ webView: WKWebView,didFail navigation: WKNavigation!,withError error: Error){errors.append(error.localizedDescription)}
}
