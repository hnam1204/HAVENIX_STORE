using hnam.Models;
using System;
using System.Linq;
using System.Web.Mvc;

namespace hnam.Controllers
{
    public class AccountController : Controller
    {
        private readonly AppDbContext db = new AppDbContext();

        // 🟩 Đăng ký (GET)
        [HttpGet]
        public ActionResult Register() => View();

        // 🟩 Đăng ký (POST)
        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult Register(
            string fullname,
            string phone,
            string address,
            string city,
            string email,
            string password,
            string confirmPassword,
            string paymentMethod)
        {
            if (string.IsNullOrWhiteSpace(fullname) || string.IsNullOrWhiteSpace(phone) ||
                string.IsNullOrWhiteSpace(address) || string.IsNullOrWhiteSpace(email) ||
                string.IsNullOrWhiteSpace(password))
            {
                ViewBag.Error = "⚠️ Vui lòng nhập đầy đủ thông tin.";
                return View();
            }

            if (password != confirmPassword)
            {
                ViewBag.Error = "⚠️ Mật khẩu xác nhận không khớp.";
                return View();
            }

            if (db.Users.Any(u => u.Email == email))
            {
                ViewBag.Error = "⚠️ Email này đã tồn tại trong hệ thống.";
                return View();
            }

            string validPayment = paymentMethod == "Chuyển khoản ngân hàng" ? paymentMethod : "Thanh toán tiền mặt";

            var newUser = new Users
            {
                UserName = fullname,
                Email = email,
                PasswordHash = password,
                Role = "Customer",
                CreatedAt = DateTime.Now
            };
            db.Users.Add(newUser);
            db.SaveChanges();

            var info = new UserInfo
            {
                UserID = newUser.UserID,
                FullName = fullname,
                Phone = phone,
                Address = address,
                City = city,
                PaymentMethod = validPayment
            };
            db.UserInfos.Add(info);
            db.SaveChanges();

            Session["UserID"] = newUser.UserID;
            Session["UserName"] = newUser.UserName;
            Session["PaymentMethod"] = validPayment; // ✅ Gán luôn sau khi đăng ký

            TempData["Success"] = "🎉 Đăng ký thành công! Chào mừng bạn đến với HAVENIX.";
            return RedirectToAction("Index", "Home");
        }

        // 🟦 Đăng nhập (GET)
        [HttpGet]
        public ActionResult Login() => View();

        // 🟦 Đăng nhập (POST)
        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult Login(string email, string password)
        {
            if (string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(password))
            {
                ViewBag.Error = "⚠️ Vui lòng nhập đầy đủ thông tin.";
                return View();
            }

            var user = db.Users.FirstOrDefault(u => u.Email == email && u.PasswordHash == password);
            if (user == null)
            {
                ViewBag.Error = "❌ Gmail hoặc mật khẩu không đúng.";
                return View();
            }

            user.LastLogin = DateTime.Now;
            db.SaveChanges();

            Session["UserID"] = user.UserID;
            Session["UserName"] = user.UserName;

            // ✅ Load phương thức thanh toán từ UserInfo
            var info = db.UserInfos.FirstOrDefault(u => u.UserID == user.UserID);
            Session["PaymentMethod"] = info?.PaymentMethod ?? "Thanh toán tiền mặt";

            if (TempData["CheckoutRedirect"] != null)
                return RedirectToAction("Checkout", "Cart");

            return RedirectToAction("Index", "Home");
        }

        // 🟥 Đăng xuất
        public ActionResult Logout()
        {
            Session.Clear();
            TempData["Success"] = "🚪 Bạn đã đăng xuất.";
            return RedirectToAction("Index", "Home");
        }

        // ✅ API kiểm tra đăng nhập (AJAX)
        [HttpGet]
        public ActionResult CheckLogin()
        {
            bool isLoggedIn = Session["UserID"] != null;
            return Json(new { isLoggedIn }, JsonRequestBehavior.AllowGet);
        }

        // 👤 Trang thông tin cá nhân (GET)
        [HttpGet]
        public ActionResult MyProfile()
        {
            if (Session["UserID"] == null)
            {
                return RedirectToAction("Login");
            }

            int userId = (int)Session["UserID"];

            var userInfo = db.UserInfos.FirstOrDefault(u => u.UserID == userId);
            if (userInfo == null)
            {
                TempData["Error"] = "❌ Không tìm thấy thông tin người dùng.";
                return RedirectToAction("Login");
            }

            // ✅ Danh sách đơn hàng đã mua
            var orders = db.Orders
                .Where(o => o.UserID == userId)
                .OrderByDescending(o => o.OrderDate)
                .ToList();

            ViewBag.Orders = orders;
            return View(userInfo);
        }

        // 👤 Cập nhật thông tin cá nhân (POST)
        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult MyProfile(string fullName, string phone, string address, string city, string paymentMethod)
        {
            if (Session["UserID"] == null)
            {
                return RedirectToAction("Login");
            }

            int userId = (int)Session["UserID"];

            var userInfo = db.UserInfos.FirstOrDefault(u => u.UserID == userId);
            if (userInfo == null)
            {
                TempData["Error"] = "❌ Không tìm thấy thông tin người dùng.";
                return RedirectToAction("Login");
            }

            // Cập nhật thông tin
            userInfo.FullName = fullName;
            userInfo.Phone = phone;
            userInfo.Address = address;
            userInfo.City = city;
            userInfo.PaymentMethod = paymentMethod;
            db.SaveChanges();

            // ✅ Cập nhật lại Session sau khi thay đổi
            Session["PaymentMethod"] = paymentMethod;

            TempData["Success"] = "✅ Cập nhật thông tin thành công!";

            // Load lại orders
            var orders = db.Orders
                .Where(o => o.UserID == userId)
                .OrderByDescending(o => o.OrderDate)
                .ToList();

            ViewBag.Orders = orders;
            return View(userInfo);
        }
    }
}
