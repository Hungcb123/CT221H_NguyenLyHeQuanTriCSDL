public class temp {
    static double tinhCanhHuyen() {
        int a = (int) (Math.random() * 20) + 1;
        int b = (int) (Math.random() * 20) + 1;
        double c = Math.sqrt(Math.pow(a, 2) + Math.pow(b, 2));
        System.out.println("a = " + a + " b = " + b + " Canh huyen = " + c);
        return c;
    }

    public static void main(String[] args) {
        // De 1
        System.out.println("=== De 1 ===");
        tinhCanhHuyen();

        // De 2
        System.out.println("=== De 2 ===");
        double maxRes = 0;
        for (int i = 0; i < 10; i++) {
            double c = tinhCanhHuyen();
            if (maxRes < c) {
                maxRes = c;
            }
        }
        System.out.println("Canh huyen lon nhat = " + maxRes);
    }
}