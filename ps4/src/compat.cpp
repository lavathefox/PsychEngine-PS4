extern "C" int __cxa_thread_atexit_impl(void (*func)(void *), void *obj, void *dso_handle)
{
    (void)func;
    (void)obj;
    (void)dso_handle;
    return 0;
}
