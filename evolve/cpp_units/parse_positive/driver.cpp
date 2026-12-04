int main(){
    try { printf("%ld\n", parse_positive(5)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    try { printf("%ld\n", parse_positive(100)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    try { printf("%ld\n", parse_positive(-3)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    try { printf("%ld\n", parse_positive(0)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    try { printf("%ld\n", parse_positive(1)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    try { printf("%ld\n", parse_positive(2)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    try { printf("%ld\n", parse_positive(1000000)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    try { printf("%ld\n", parse_positive(-1)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    try { printf("%ld\n", parse_positive(3000000)); } catch (const std::runtime_error& e) { printf("invalid\n"); }
    return 0;
}
